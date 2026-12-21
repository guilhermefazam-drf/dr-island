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
}

extension IslandPalette {
    /// The dot's colour for a row's emphasis: red for danger, the accent for attention, none otherwise.
    public func mark(for emphasis: RowEmphasis) -> ThemeColor? {
        switch emphasis {
        case .danger: red
        case .attention: accent
        case .none: nil
        }
    }
}
