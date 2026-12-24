import Foundation

/// How much a list row asks for attention. In the calm look it becomes a small dot before the row instead of a tint.
public enum RowEmphasis: Int, Comparable, Sendable {
    case none, attention, danger

    /// An alert's tone as row emphasis: critical is danger, warning and info need the user, the rest is quiet.
    public init(tone: PRChange.Tone) {
        switch tone {
        case .critical: self = .danger
        case .warning, .info: self = .attention
        case .success, .neutral: self = .none
        }
    }

    public static func < (a: RowEmphasis, b: RowEmphasis) -> Bool { a.rawValue < b.rawValue }

    /// A PR row: danger when CodeRabbit flagged it or CI fails; otherwise its unseen change and, for a review that
    /// waits on the user, its reason, except a plain request or an info one (so «A rever» is not all dots).
    public static func pullRequest(flagged: Bool, ciFailing: Bool, change: PRChange.Tone?, reviewReason: PRChange.Tone?) -> RowEmphasis {
        if flagged || ciFailing { return .danger }
        let fromChange = change.map(RowEmphasis.init(tone:)) ?? .none
        let fromReason = reviewReason.flatMap { $0 == .info ? nil : RowEmphasis(tone: $0) } ?? .none
        return max(fromChange, fromReason)
    }
}

extension IslandPalette {
    /// An alert tone's colour (pulse, dots, tags). In the calm look anything that needs the user is the accent.
    public func toneColor(_ tone: PRChange.Tone) -> ThemeColor {
        switch tone {
        case .critical: red
        case .warning: quietChrome ? accent : amber
        case .info: quietChrome ? accent : info
        case .success: green
        case .neutral: neutral
        }
    }

    /// The dot's colour for a row's emphasis: red for danger, the accent for attention, none otherwise.
    public func mark(for emphasis: RowEmphasis) -> ThemeColor? {
        switch emphasis {
        case .danger: red
        case .attention: accent
        case .none: nil
        }
    }
}
