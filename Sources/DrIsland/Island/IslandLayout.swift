import DrIslandCore
import SwiftUI

enum IslandLayout {
    /// Spare room around the island so the springs can overshoot without being clipped by the panel.
    static let overshootX: CGFloat = 24
    static let overshootY: CGFloat = 28
    static let maxPullRequestRows = 4
    static let maxJiraRows = 4
    static let maxPeekRows = 4
    /// The mini island: small enough not to cover the menu bar around the notch.
    static let peekWidth: CGFloat = 320
    /// The notice inside the open island, which has room for most titles.
    static let noticeWidth: CGFloat = 420
    static let peekRowHeight: CGFloat = 22
    /// The launch splash row: the Doutor Finanças logo, taller than an alert row.
    static let splashRowHeight: CGFloat = 40
    /// Rows shown per section after "+N mais" (anything beyond is summarised).
    static let expandedRowLimit = 8
    static let prHeaderHeight: CGFloat = 26

    // The «Gestão» page: header strip, the burndown card (title, chart, legend, summary) and the gaps between.
    static func managementHeader(_ m: IslandMetrics) -> CGFloat { m.room(24) }
    static func managementSummary(_ m: IslandMetrics) -> CGFloat { m.room(18) }
    /// The plot of a «Gestão» card (its legend lives in the card header).
    static func managementChart(_ m: IslandMetrics) -> CGFloat { m.room(m.rowHasMeta ? 136 : 88) }
    /// A «Gestão» card's content: the header, the chart and the summary pills, 8 pt apart.
    static func managementCardContent(_ m: IslandMetrics) -> CGFloat {
        CGFloat(m.cardHeader) + 8 + managementChart(m) + 8 + managementSummary(m)
    }
    /// The cards of the «Gestão» page: four in a column, or two rows of two when the island is wide.
    static func managementGrid(columns: Int, metrics m: IslandMetrics) -> CGFloat {
        let rows: CGFloat = columns >= 2 ? 2 : 4
        return rows * CGFloat(m.card(Double(managementCardContent(m)))) + (rows - 1) * CGFloat(m.cardGap)
    }

    // Content heights of the blocks; a block drawn on a card adds the density's card padding on each side.
    /// The Claude card's bar gauge under its header: the big percentage, the bar and the week row.
    static func claudeBarBody(_ m: IslandMetrics) -> CGFloat { m.room(76) }
    /// The "esgota às" chip and its spacing.
    static func forecastExtra(_ m: IslandMetrics) -> CGFloat { m.room(19) + 8 }
    static func costTileHeight(_ m: IslandMetrics) -> CGFloat { m.room(38) }
    static func costExtra(_ m: IslandMetrics) -> CGFloat { 8 + costTileHeight(m) }
    static func historyContent(_ m: IslandMetrics) -> CGFloat { m.room(42) }

    static func baseHeight(_ metrics: NotchMetrics) -> CGFloat { metrics.height + 116 }
    /// The room the panel keeps for the widest island: the widest layout, and more on a screen that has it, for bigger text.
    static func panelSize(_ metrics: NotchMetrics, screenWidth: CGFloat) -> CGSize {
        let widest = CGFloat(IslandLayoutConfig.maxWidth), biggest = widest * CGFloat(IslandTextScale.range.upperBound / 100)
        return CGSize(
            width: max(widest, min(biggest, availableWidth(screenWidth))) + 2 * overshootX, height: maxHeight(metrics) + overshootY)
    }
    /// How wide bigger text may make the island: the screen less a margin on each side.
    static func availableWidth(_ screenWidth: CGFloat) -> CGFloat { screenWidth - 40 }

    /// The tallest island possible: every block in a single column, the lists fully expanded. Uses the roomiest
    /// density, so the panel is big enough for any.
    static func maxHeight(_ metrics: NotchMetrics) -> CGFloat {
        let m = IslandMetrics.forDensity(.regular)
        func card(_ content: CGFloat) -> CGFloat { CGFloat(m.card(Double(content))) }
        let prRowHeight = CGFloat(m.rowHeight), sectionSpacing = CGFloat(m.sectionSpacing)
        let claude = card(CGFloat(m.cardHeader) + 8 + max(claudeBarBody(m) + forecastExtra(m), CGFloat(m.ringSize)) + costExtra(m))
        let blocks =
            claude + card(FocusBlock.contentHeight(m)) + card(MusicBlock.maxContentHeight(m)) + card(UsageHistoryChart.contentHeight(m))
            + 18  // the footer row with the shortcuts
            + card(BriefingBlock.contentHeight(rows: BriefingBlock.maxRows, metrics: m)) + card(TimelineBlock.contentHeight(m))
        let lists = 4 * (prHeaderHeight + CGFloat(expandedRowLimit + 2) * prRowHeight)
        // Bento adds up to two rows of numbers (one column: a 2 × 2 grid).
        let bento = 2 * card(KPITile.contentHeight(m)) + 3 * sectionSpacing
        return metrics.height + 6 + 10 + blocks + lists + bento + 12 * sectionSpacing
    }
}
