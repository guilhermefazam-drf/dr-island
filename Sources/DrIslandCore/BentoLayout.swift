import Foundation

/// The Bento style's composition rules, free of UI so they can be tested.
public enum BentoLayout {
    /// The big numbers on top.
    public enum KPI: String, CaseIterable, Codable, Sendable {
        case claude, pullRequests, sprint, focus, jira, alerts

        /// Its name in the «Editar» mode (the island itself may say more, such as the sprint's name).
        public var title: String {
            switch self {
            case .claude: "Claude"
            case .pullRequests: "PRs"
            case .sprint: "Sprint"
            case .focus: "Foco"
            case .jira: "Jira"
            case .alerts: "Avisos"
            }
        }

        public var icon: String {
            switch self {
            case .claude: "sparkle"
            case .pullRequests: "arrow.triangle.pull"
            case .sprint: "flag"
            case .focus: "timer"
            case .jira: "checklist"
            case .alerts: "bell"
            }
        }

        /// The block whose colour it wears.
        public var block: IslandBlock {
            switch self {
            case .claude: .claude
            case .pullRequests: .pullRequests
            case .sprint: .sprint
            case .focus: .focus
            case .jira: .jira
            case .alerts: .alerts
            }
        }
    }

    /// Numbers per row: two (a 2 × 2 grid) in one column, four in two, six in three.
    public static func perRow(columns: Int) -> Int {
        switch columns {
        case ...1: 2
        case 2: 4
        default: 6
        }
    }

    /// Claude, PRs, sprint and focus; with three columns also Jira and alerts.
    public static func shownKPIs(columns: Int) -> Set<KPI> {
        columns >= 3 ? Set(KPI.allCases) : [.claude, .pullRequests, .sprint, .focus]
    }

    /// The numbers on top, in the user's `order`: those shown for the column count, minus sources that are off.
    public static func kpis(columns: Int, available: Set<KPI>, order: [KPI] = KPI.allCases) -> [KPI] {
        let shown = shownKPIs(columns: columns)
        return order.filter { shown.contains($0) && available.contains($0) }
    }

    /// The order after moving `kpi` to `index` among `subset` (the numbers the editor shows, a part of `order`): the
    /// subset's places in the whole order are kept, so the numbers hidden at this column count do not move.
    public static func reordering(_ order: [KPI], subset: [KPI], moving kpi: KPI, to index: Int) -> [KPI] {
        guard subset.contains(kpi) else { return order }
        var visible = subset.filter { $0 != kpi }
        visible.insert(kpi, at: min(max(index, 0), visible.count))
        let members = Set(subset)
        var next = visible.makeIterator()
        return order.map { members.contains($0) ? next.next()! : $0 }
    }

    /// Rows of numbers for `count` numbers.
    public static func kpiRows(count: Int, columns: Int) -> Int {
        let per = perRow(columns: columns)
        return count == 0 ? 0 : (count + per - 1) / per
    }

    /// Blocks shown elsewhere in Bento: Claude and focus as numbers, music in the dock and, under three columns,
    /// the alerts in the events strip.
    public static func isHeldOutside(_ block: IslandBlock, columns: Int) -> Bool {
        switch block {
        case .claude, .focus, .music: true
        case .alerts: columns < 3
        default: false
        }
    }

    /// The lists under the numbers: the user's own columns, in their order, minus the blocks shown elsewhere.
    public static func listColumns(_ layout: IslandLayoutConfig) -> [[IslandBlock]] {
        layout.columns.map { $0.filter { !isHeldOutside($0, columns: layout.columnCount) } }
    }
}
