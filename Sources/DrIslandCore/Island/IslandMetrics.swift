import Foundation

/// The sizes of the island's cards, rows and type for one density. Views and the height maths both read these,
/// so what is drawn and the panel size always agree.
public struct IslandMetrics: Equatable, Sendable {
    public var cardPadding: Double
    /// Left and right space inside a card, between two columns, and between the columns and the island's edges.
    public var cardSidePadding: Double
    public var columnGap: Double
    public var sideMargin: Double
    /// Vertical space between two cards in a column.
    public var cardGap: Double
    public var cardRadius: Double
    public var rowHeight: Double
    /// Normal's roomier cards: the numbers, the music and the focus timer have a second line of details. The rows of PRs
    /// and tasks are always one line (`ListRow`).
    public var rowHasMeta: Bool
    /// The title row of a list inside a card ("Os meus PRs", "Aprovações").
    public var listHeader: Double
    /// The rule (and its spacing) between two lists in one card.
    public var listRule: Double
    /// The card's own title row.
    public var cardHeader: Double
    public var tile: Double
    public var titleSize: Double
    public var bodySize: Double
    public var metaSize: Double
    public var ringSize: Double
    public var dockIcon: Double
    /// Space between the columns' blocks and before the shortcuts dock.
    public var sectionSpacing: Double
    /// How much bigger than the design the text is (`scaled(by:)`).
    public var textScale: Double = 1

    public static func forDensity(_ density: IslandDensity) -> IslandMetrics {
        switch density {
        case .regular: regular
        case .compact: compact
        }
    }

    /// Normal («Camadas»): roomier cards.
    public static let regular = IslandMetrics(
        cardPadding: 14, cardSidePadding: 14, columnGap: 24, sideMargin: 24, cardGap: 12, cardRadius: 18, rowHeight: 26, rowHasMeta: true,
        listHeader: 20, listRule: 13, cardHeader: 26, tile: 24,
        titleSize: 13, bodySize: 13, metaSize: 11.5, ringSize: 84, dockIcon: 30, sectionSpacing: 12)

    /// Compacto: today's sizes in the new style, so the island is never taller than before.
    public static let compact = IslandMetrics(
        cardPadding: 9, cardSidePadding: 9, columnGap: 16, sideMargin: 24, cardGap: 8, cardRadius: 12, rowHeight: 22, rowHasMeta: false,
        listHeader: 16, listRule: 9, cardHeader: 20, tile: 18,
        titleSize: 11.5, bodySize: 11.5, metaSize: 10.5, ringSize: 52, dockIcon: 22, sectionSpacing: 8)

    /// The metrics a theme draws with: the calm look has less air inside and between cards and rows, to fit more.
    /// Type and icon sizes are the density's.
    public static func forDensity(_ density: IslandDensity, theme: IslandTheme) -> IslandMetrics {
        var m = forDensity(density)
        guard theme == .neutro else { return m }
        let regular = density == .regular
        m.cardPadding = regular ? 10 : 7
        m.cardGap = regular ? 8 : 6
        m.sectionSpacing = regular ? 8 : 6
        m.rowHeight = regular ? 24 : 20
        m.listRule = regular ? 9 : 7
        m.cardSidePadding = regular ? 10 : 8
        m.columnGap = regular ? 10 : 8
        m.sideMargin = 14
        return m
    }

    /// The same look with bigger text: the type and what is sized around it (rows, headers, tiles, the ring). The spacing
    /// between cards stays, so the room goes to the text.
    public func scaled(by factor: Double) -> IslandMetrics {
        guard factor != 1 else { return self }
        var m = self
        m.textScale = textScale * factor
        m.titleSize *= factor
        m.bodySize *= factor
        m.metaSize *= factor
        m.rowHeight = (rowHeight * factor).rounded()
        m.listHeader = (listHeader * factor).rounded()
        m.cardHeader = (cardHeader * factor).rounded()
        m.tile = (tile * factor).rounded()
        m.ringSize = (ringSize * factor).rounded()
        return m
    }

    /// A type size that is not one of the density's (a chart's axis, a badge), at the user's text size.
    public func type(_ size: Double) -> Double { size * textScale }

    /// A height or width that holds text, at the user's text size, in whole points.
    public func room(_ size: Double) -> Double { textScale == 1 ? size : (size * textScale).rounded(.up) }

    /// A card's height for content of the given height.
    public func card(_ content: Double) -> Double { content + 2 * cardPadding }

    /// A titled list: nothing when empty, otherwise its header, a 2 pt gap and the rows.
    public func listSection(rows: Int) -> Double {
        rows == 0 ? 0 : listHeader + 2 + Double(rows) * rowHeight
    }

    /// A card with one untitled list under its header (a tabbed or single-list card).
    public func listCard(rows: Int) -> Double {
        card(cardHeader + Double(rows) * rowHeight)
    }

    /// A card holding titled lists one under the other (empty ones take no room), separated by rules.
    public func listCard(sections: [Int]) -> Double {
        let nonEmpty = sections.filter { $0 > 0 }
        let lists = nonEmpty.reduce(0) { $0 + listSection(rows: $1) }
        return card(cardHeader + lists + Double(max(nonEmpty.count - 1, 0)) * listRule)
    }

    /// Titled lists with untitled rows (notes) above or below them.
    public func listCard(untitled rows: Int, sections: [Int]) -> Double {
        listCard(sections: sections) + Double(rows) * rowHeight
    }
}
