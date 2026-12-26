import Foundation

/// Links other apps can open in LD Manager. They only navigate: no link starts, stops,
/// edits or removes anything.
///
///     ldmanager://job?label=com.example.report&scope=user
///     ldmanager://doctor
///     ldmanager://doctor?label=com.example.report
///
/// `scope` is `user`, `allUsers`, `system` or `apple`; without it the first job with that label wins.
public enum IncomingLink: Equatable, Sendable {
    public enum Scope: String, Sendable {
        case user, allUsers, system, apple

        public func contains(_ scope: JobScope) -> Bool {
            self == .apple ? scope.isApple : scope.rawValue == rawValue
        }
    }

    case job(label: String, scope: Scope?)
    case doctor(label: String?)

    public static let scheme = "ldmanager"

    public init?(_ url: URL) {
        guard url.scheme?.lowercased() == Self.scheme,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        func value(_ name: String) -> String? {
            // Shown to the user when a job isn't found, so keep it short and on one line.
            guard let v = parts.queryItems?.first(where: { $0.name == name })?.value, !v.isEmpty, v.count <= 512,
                  !v.unicodeScalars.contains(where: CharacterSet.controlCharacters.union(.newlines).contains) else { return nil }
            return v
        }
        switch parts.host?.lowercased() {
        case "job":
            guard let label = value("label") else { return nil }
            self = .job(label: label, scope: value("scope").flatMap(Scope.init))
        case "doctor":
            self = .doctor(label: value("label"))
        default:
            return nil
        }
    }
}

/// The app a job belongs to, as far as its plist and program path tell.
public struct OwningApp: Equatable, Sendable {
    /// nil when the app is gone and the plist doesn't name it.
    public let bundleID: String?
    public let isInstalled: Bool

    /// `installed` says whether an app with a bundle identifier exists on this Mac.
    public init?(_ definition: JobDefinition, installed: (String) -> Bool) {
        // "AssociatedBundleIdentifiers" is a string or an array of them.
        let associated = (definition.raw["AssociatedBundleIdentifiers"] as? String).map { [$0] }
            ?? definition.raw["AssociatedBundleIdentifiers"] as? [String] ?? []
        let path = definition.program.flatMap(Self.outermostApp)
        if let path, let info = NSDictionary(contentsOfFile: path + "/Contents/Info.plist"),
           let id = info["CFBundleIdentifier"] as? String {
            bundleID = id
            isInstalled = true
        } else if let present = associated.first(where: installed) {
            bundleID = present
            isInstalled = true
        } else if let named = associated.first {
            bundleID = named
            isInstalled = false
        } else if let path, !FileManager.default.fileExists(atPath: path) {
            bundleID = nil
            isInstalled = false
        } else {
            return nil
        }
    }

    /// "/Applications/X.app" for "/Applications/X.app/Contents/Helpers/Y.app/Contents/MacOS/y".
    static func outermostApp(_ path: String) -> String? {
        guard path.hasPrefix("/") else { return nil }
        let parts = (path as NSString).pathComponents
        guard let i = parts.firstIndex(where: { $0.lowercased().hasSuffix(".app") }), i < parts.count - 1 else { return nil }
        return NSString.path(withComponents: Array(parts[...i]))
    }
}

/// Links into Sauber, which shows whole apps and what removed ones left behind.
public enum SauberLink {
    public static let bundleID = "io.github.roeehrl.sauber"
    /// Where to get Sauber. Empty until it has a public release, which hides the suggestion.
    public static let downloadPage = ""

    public static func url(for app: OwningApp, label: String) -> URL? {
        var c = URLComponents()
        c.scheme = "sauber"
        if let id = app.bundleID {
            c.host = "applications"
            c.queryItems = [URLQueryItem(name: "bundle", value: id)]
            if !app.isInstalled { c.queryItems?.append(URLQueryItem(name: "tab", value: "leftovers")) }
        } else {
            c.host = "startup"
            c.queryItems = [URLQueryItem(name: "label", value: label)]
        }
        return c.url
    }
}
