import Foundation

/// The colour tokens of one island theme. Views read these instead of literal colours.
public struct IslandPalette: Equatable, Sendable {
    /// The island's background, top to bottom (one stop = flat colour).
    public var base: [ThemeColor]
    /// The colour right under the physical notch (the Claro theme keeps it black).
    public var collar: ThemeColor
    public var surface: ThemeColor
    public var surfaceRaised: ThemeColor
    public var border: ThemeColor
    /// The 1 pt light line along the top edge of a card.
    public var highlight: ThemeColor
    public var text: ThemeColor
    public var textSecondary: ThemeColor
    public var textTertiary: ThemeColor
    public var accent: ThemeColor
    public var green: ThemeColor
    public var amber: ThemeColor
    public var red: ThemeColor
    public var purple: ThemeColor
    public var pink: ThemeColor
    public var orange: ThemeColor
    /// Informational alerts (a new comment, a status change).
    public var info: ThemeColor
    /// Alerts and tags with no tone of their own.
    public var neutral: ThemeColor
    public var isLight: Bool
    /// The calm look: shared views drop their coloured tiles, capsules and row tints (only the Calma theme).
    public var quietChrome: Bool = false

    /// The fill behind a block's icon tile: the source colour at 20 %, or a plain raised surface in the calm look.
    public func tileFill(for block: IslandBlock) -> ThemeColor {
        quietChrome ? surfaceRaised : source(block).withAlpha(0.2)
    }

    /// A row's key («APP-512», «#1482»): quiet, but on a painted row the quiet grey is too faint to read.
    public func rowKey(tinted: Bool) -> ThemeColor { tinted ? textSecondary : textTertiary }

    /// The colour that identifies where a block's data comes from (its tile, alert dot and pulse).
    public func source(_ block: IslandBlock) -> ThemeColor {
        if quietChrome { return textSecondary }
        return switch block {
        case .claude: orange
        case .pullRequests: purple
        case .sprint, .jira, .backlog, .history, .timeline: accent
        case .focus: green
        case .music: pink
        case .alerts, .briefing: amber
        }
    }
}
