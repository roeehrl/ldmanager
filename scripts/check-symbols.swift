// Fails when an SF Symbol named in the app doesn't exist on the macOS running this script,
// where it would show as an empty space. Usage: swift scripts/check-symbols.swift <folder>...
import AppKit

/// Names passed straight to a view, and dotted names that code returns, like "stop.circle".
let argument = #/(?:systemImage|systemName|systemSymbolName): *([^\n]*)/#
let literal = #/"([a-z0-9]+(?:\.[a-z0-9]+)*)"/#
let returned = #/(?:return|[:?]) *"([a-z]+(?:\.[a-z0-9]+)+)"/#
let notSymbols = #/^(?:com|io|dev|org|public)\./#

var names: Set<String> = []
for folder in CommandLine.arguments.dropFirst() {
    for case let url as URL in FileManager.default.enumerator(at: URL(filePath: folder), includingPropertiesForKeys: nil)!
    where url.pathExtension == "swift" {
        let source = try String(contentsOf: url, encoding: .utf8)
        for match in source.matches(of: argument) {
            for name in match.1.matches(of: literal) { names.insert(String(name.1)) }
        }
        for match in source.matches(of: returned) where match.1.firstMatch(of: notSymbols) == nil {
            names.insert(String(match.1))
        }
    }
}
let missing = names.filter { NSImage(systemSymbolName: $0, accessibilityDescription: nil) == nil }.sorted()
print("\(names.count) symbols checked, \(missing.count) missing")
missing.forEach { print("  missing: \($0)") }
exit(names.isEmpty || !missing.isEmpty ? 1 : 0)
