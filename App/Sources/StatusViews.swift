import LDCore
import SwiftUI

/// Status is always shape plus color, never color alone.
struct StatusGlyph: View {
    let status: JobStatus
    var size: CGFloat = 13
    /// Overrides the status title in the tooltip ("Stopped", "Stopping…").
    var title: String?

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size + 6)
            .help(title ?? status.title)
            .accessibilityLabel(title ?? status.title)
    }

    var symbol: String {
        switch status {
        case .running: "circle.fill"
        case .stopping: "stop.circle"
        case .restarting: "arrow.triangle.2.circlepath"
        case .idle: "circle"
        case .failed: "exclamationmark.triangle.fill"
        case .disabled: "pause.circle"
        case .blocked: "nosign"
        case .notLoaded: "circle.dashed"
        case .invalid: "questionmark.diamond.fill"
        case .placeholder: "doc"
        }
    }

    var color: Color {
        switch status {
        case .running, .restarting: .green
        case .idle, .disabled, .notLoaded, .stopping, .placeholder: .secondary
        case .failed, .blocked: .orange
        case .invalid: .purple
        }
    }
}

struct CheckMark: View {
    let passed: Bool?

    var body: some View {
        Image(systemName: passed == true ? "checkmark.circle.fill" : passed == false ? "xmark.circle.fill" : "minus.circle")
            .foregroundStyle(passed == true ? .green : passed == false ? .orange : .secondary)
            .accessibilityLabel(passed == true ? String(localized: "Pass") : passed == false ? String(localized: "Fail") : String(localized: "Skipped"))
    }
}

struct SectionLabel: View {
    let text: Text
    init(_ key: LocalizedStringKey) { self.text = Text(key) }
    init(verbatim text: String) { self.text = Text(verbatim: text) }

    var body: some View {
        text
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

struct Chip: View {
    let text: String
    var mono = false
    var tint: Color = .secondary

    var body: some View {
        Text(text)
            .font(mono ? .caption.monospaced() : .caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 5))
            .foregroundStyle(tint == .secondary ? Color.primary.opacity(0.75) : tint)
    }
}

extension Job {
    var resultColor: Color {
        switch status {
        case .failed, .blocked: .orange
        case .invalid: .purple
        default: .secondary
        }
    }
}
