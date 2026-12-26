import AppKit
import LDCore
import SwiftUI

/// For a job that belongs to an app: a way to that app (or what it left behind) in Sauber.
/// Without Sauber, one dismissable line, and only when the app is gone.
struct SauberRow: View {
    let job: Job
    @AppStorage("sauberSuggestionDismissed") private var dismissed = false
    @State private var app: OwningApp?
    @State private var sauber: URL?

    var body: some View {
        // The empty state still needs a view for .task to run on.
        VStack(alignment: .leading, spacing: 0) {
            if let app {
                if let sauber {
                    Button(app.isInstalled ? String(localized: "Show This App in Sauber") : String(localized: "Find Leftovers in Sauber"), systemImage: "arrow.up.forward.app") {
                        open(app, with: sauber)
                    }
                    .controlSize(.small)
                    .help(app.isInstalled ? String(localized: "Opens the app this job belongs to in Sauber.")
                          : String(localized: "This job’s app is gone. Sauber shows what it left behind; nothing is removed until you say so there."))
                } else if !app.isInstalled, !dismissed, let page = URL(string: SauberLink.downloadPage) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("The app is gone. Sauber, a free app, finds what it left behind.")
                            .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Link("Get Sauber", destination: page)
                        Spacer(minLength: 0)
                        Button("Don’t Show Again", systemImage: "xmark") { dismissed = true }
                            .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
                            .help("Don’t show this again")
                    }
                    .font(.caption)
                }
            }
        }
        .task(id: job.id) {
            // Apple’s jobs belong to macOS, not to an app someone could look into or remove.
            app = job.scope.isApple ? nil : OwningApp(job.definition) { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
            sauber = Self.installedSauber()
        }
    }

    /// Sauber, if it is here and this copy opens sauber:// links.
    static func installedSauber() -> URL? {
        guard let link = URL(string: "sauber://startup") else { return nil }
        return NSWorkspace.shared.urlsForApplications(toOpen: link).first {
            Bundle(url: $0)?.bundleIdentifier == SauberLink.bundleID
        }
    }

    func open(_ app: OwningApp, with sauber: URL) {
        guard let link = SauberLink.url(for: app, label: job.label) else { return }
        NSWorkspace.shared.open([link], withApplicationAt: sauber, configuration: NSWorkspace.OpenConfiguration())
    }
}
