import Foundation

/// The pieces of the expanded island that can be placed in a column. (The shortcuts dock is not one: it always sits
/// centred under the columns.)
public enum IslandBlock: String, CaseIterable, Codable, Sendable {
    case claude, pullRequests, sprint, backlog, jira, focus, history, music, alerts, briefing, timeline

    /// The card's name, the same one its header shows in the island.
    public var title: String {
        switch self {
        case .claude: return "Claude"
        case .pullRequests: return "Pull requests"
        case .sprint: return "Sprint atual"
        case .jira: return "Jira"
        case .backlog: return "Backlog"
        case .focus: return "Foco"
        case .history: return "Uso · 14 dias"
        case .music: return "Música"
        case .alerts: return "Avisos recentes"
        case .briefing: return "Resumo do dia"
        case .timeline: return "Hoje"
        }
    }

    public var icon: String {
        switch self {
        case .claude: return "gauge.with.dots.needle.50percent"
        case .pullRequests: return "arrow.triangle.pull"
        case .sprint: return "flag.checkered"
        case .jira: return "checklist"
        case .backlog: return "tray.full"
        case .focus: return "timer"
        case .history: return "chart.bar"
        case .music: return "music.note"
        case .alerts: return "bell"
        case .briefing: return "sunrise"
        case .timeline: return "clock.arrow.circlepath"
        }
    }
}

/// Which blocks the island shows in which of its 1–3 equal-width columns, in order. The island is always symmetric
/// around the notch, so there is no "empty side": the column count alone sets the width.
public struct IslandLayoutConfig: Codable, Equatable, Sendable {
    public static let maxColumns = 3
    /// Most width that can be added to each column (pt).
    public static let maxExtraColumnWidth: Double = 120
    public private(set) var columns: [[IslandBlock]]
    /// Width added to every column on top of the default, so a layout can have wider (or, below zero, narrower) columns.
    public private(set) var extraColumnWidth: Double
    /// Bento's numbers on top, in the user's order (every one exactly once; which of them show depends on the column
    /// count and the sources that are on, see `BentoLayout.kpis`).
    public private(set) var kpiOrder: [BentoLayout.KPI]
    /// Blocks the user hid: they keep their place in `columns` (so showing one again puts it back where it was) but the
    /// island leaves their card out. Separate from the sources' own switches in Settings.
    public private(set) var hidden: Set<IslandBlock>

    public init(
        columns: [[IslandBlock]], extraColumnWidth: Double = 0, kpiOrder: [BentoLayout.KPI] = BentoLayout.KPI.allCases,
        hidden: Set<IslandBlock> = []
    ) {
        self.columns = columns
        self.hidden = hidden
        self.extraColumnWidth = min(max(extraColumnWidth, -60), Self.maxExtraColumnWidth)
        var seen = Set<BentoLayout.KPI>()
        let kept = kpiOrder.filter { seen.insert($0).inserted }
        self.kpiOrder = kept + BentoLayout.KPI.allCases.filter { !seen.contains($0) }
        normalize()
    }

    /// The same layout with other columns (the width, the numbers' order and the hidden blocks are kept).
    private func with(columns: [[IslandBlock]]) -> IslandLayoutConfig {
        IslandLayoutConfig(columns: columns, extraColumnWidth: extraColumnWidth, kpiOrder: kpiOrder, hidden: hidden)
    }

    public func withExtraColumnWidth(_ extra: Double) -> IslandLayoutConfig {
        IslandLayoutConfig(columns: columns, extraColumnWidth: extra, kpiOrder: kpiOrder, hidden: hidden)
    }

    public func withKPIOrder(_ order: [BentoLayout.KPI]) -> IslandLayoutConfig {
        IslandLayoutConfig(columns: columns, extraColumnWidth: extraColumnWidth, kpiOrder: order, hidden: hidden)
    }

    /// The same layout with these blocks hidden (and every other one shown).
    public func withHidden(_ blocks: Set<IslandBlock>) -> IslandLayoutConfig {
        IslandLayoutConfig(columns: columns, extraColumnWidth: extraColumnWidth, kpiOrder: kpiOrder, hidden: blocks)
    }

    /// Hides or shows one block; its place in the columns does not change.
    public func setting(_ block: IslandBlock, hidden isHidden: Bool) -> IslandLayoutConfig {
        withHidden(isHidden ? hidden.union([block]) : hidden.subtracting([block]))
    }

    public func isHidden(_ block: IslandBlock) -> Bool { hidden.contains(block) }

    /// The columns without the hidden blocks: what the island lays out (before each card's own rules about being empty).
    public var shownColumns: [[IslandBlock]] { columns.map { $0.filter { !hidden.contains($0) } } }

    /// One of the presets, keeping this layout's column width and hidden blocks (the numbers' order is the preset's).
    public func arranged(like preset: IslandLayoutConfig) -> IslandLayoutConfig {
        IslandLayoutConfig(columns: preset.columns, extraColumnWidth: extraColumnWidth, kpiOrder: preset.kpiOrder, hidden: hidden)
    }

    public static let vertical = IslandLayoutConfig(columns: [
        [.briefing, .claude, .pullRequests, .sprint, .backlog, .jira, .focus, .history, .music, .timeline, .alerts]
    ])
    public static let twoColumns = IslandLayoutConfig(columns: [
        [.briefing, .claude, .focus, .music, .history, .alerts], [.pullRequests, .sprint, .backlog, .jira, .timeline],
    ])
    public static let threeColumns = IslandLayoutConfig(columns: [
        [.briefing, .claude, .focus, .history], [.pullRequests, .sprint, .backlog, .jira], [.music, .timeline, .alerts],
    ])

    /// The recommended arrangement for a number of columns.
    public static func preset(columns: Int) -> IslandLayoutConfig {
        switch columns {
        case ...1: .vertical
        case 2: .twoColumns
        default: .threeColumns
        }
    }

    public var columnCount: Int { columns.count }

    /// Total width of the island: 400 pt for one column (as it always was), 2 × 330 or 3 × 290 beyond that.
    /// Compacto is narrower: 340, 560 and 740 pt.
    public static func width(columns: Int, density: IslandDensity = .regular) -> Double {
        switch (columns, density) {
        case (...1, .regular): return 400
        case (2, .regular): return 660
        case (_, .regular): return 870
        case (...1, .compact): return 340
        case (2, .compact): return 560
        case (_, .compact): return 740
        }
    }
    /// Bento is wider from two columns on, for the row of numbers on top: 780 / 960 pt (Compacto 620 / 800);
    /// one column keeps Camadas' width (its numbers go in a 2 × 2 grid).
    public static func width(columns: Int, density: IslandDensity = .regular, style: IslandStyle) -> Double {
        guard style == .bento else { return width(columns: columns, density: density) }
        switch (columns, density) {
        case (...1, _): return width(columns: 1, density: density)
        case (2, .regular): return 780
        case (_, .regular): return 960
        case (2, .compact): return 620
        case (_, .compact): return 800
        }
    }
    public func width(density: IslandDensity = .regular, style: IslandStyle = .camadas) -> Double {
        Self.width(columns: columnCount, density: density, style: style) + Double(columnCount) * extraColumnWidth
    }
    /// The width with bigger text: it grows with it, so the titles keep their room, up to what the screen holds
    /// (`available`). Never narrower than at the design's text size.
    public func width(density: IslandDensity, style: IslandStyle, textScale: Double, available: Double) -> Double {
        let base = width(density: density, style: style)
        return max(base, min((base * textScale).rounded(), available))
    }
    public var width: Double { width(density: .regular) }
    public static var maxWidth: Double {
        IslandStyle.allCases.map { width(columns: maxColumns, style: $0) }.max()! + Double(maxColumns) * maxExtraColumnWidth
    }

    /// 1–3 columns, every block exactly once (a repeated one keeps its first place; a missing one goes to the end of the first column).
    private mutating func normalize() {
        var seen = Set<IslandBlock>()
        var result = columns.prefix(Self.maxColumns).map { column in column.filter { seen.insert($0).inserted } }
        if result.isEmpty { result = [[]] }
        let missing = IslandBlock.allCases.filter { !seen.contains($0) }
        result[0] += missing
        columns = result
    }

    public func column(of block: IslandBlock) -> Int { columns.firstIndex { $0.contains(block) } ?? 0 }

    /// Moves a block to the end of another column.
    public func moving(_ block: IslandBlock, toColumn target: Int) -> IslandLayoutConfig {
        guard columns.indices.contains(target) else { return self }
        var copy = columns.map { $0.filter { $0 != block } }
        copy[target].append(block)
        return with(columns: copy)
    }

    /// Moves a block one place up (-1) or down (+1) inside its column.
    public func shifting(_ block: IslandBlock, by offset: Int) -> IslandLayoutConfig {
        var copy = columns
        let c = column(of: block)
        guard let index = copy[c].firstIndex(of: block) else { return self }
        let target = index + offset
        guard copy[c].indices.contains(target) else { return self }
        copy[c].swapAt(index, target)
        return with(columns: copy)
    }

    /// Moves a block to `index` of `column` (counted after taking the block out, clamped to the column); an invalid
    /// column leaves the layout as it is. Used by the island's «Editar» mode when a tile is dropped.
    public func inserting(_ block: IslandBlock, column target: Int, at index: Int) -> IslandLayoutConfig {
        guard columns.indices.contains(target) else { return self }
        var copy = columns.map { $0.filter { $0 != block } }
        copy[target].insert(block, at: min(max(index, 0), copy[target].count))
        return with(columns: copy)
    }

    /// Changes the number of columns: removed columns hand their blocks to the last one kept; new columns start empty.
    public func resized(to count: Int) -> IslandLayoutConfig {
        let n = min(max(count, 1), Self.maxColumns)
        var copy = columns
        if n < copy.count {
            let extra = copy[n...].flatMap { $0 }
            copy = Array(copy[..<n])
            copy[n - 1] += extra
        } else {
            while copy.count < n { copy.append([]) }
        }
        return with(columns: copy)
    }

    public static func decode(_ json: String?) -> IslandLayoutConfig {
        json?.data(using: .utf8).flatMap { try? JSONDecoder().decode(IslandLayoutConfig.self, from: $0) } ?? .vertical
    }

    public func encoded() -> String {
        (try? JSONEncoder().encode(self)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    /// "jiraApprovals" and "outOfSprint" were blocks of their own; they now live inside the Jira card (the first one
    /// found keeps the place).
    private static func block(named name: String) -> IslandBlock? {
        ["jiraApprovals", "outOfSprint"].contains(name) ? .jira : IslandBlock(rawValue: name)
    }

    // Decoding goes through the normalising initialiser, so a hand-edited or older value is repaired.
    private enum CodingKeys: String, CodingKey { case columns, extraColumnWidth, kpiOrder, hidden }
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let raw = try container.decode([[String]].self, forKey: .columns)
        let extra = try container.decodeIfPresent(Double.self, forKey: .extraColumnWidth) ?? 0
        // Unknown names (from a newer version) are dropped; a layout saved before the order existed gets the default.
        let order = (try container.decodeIfPresent([String].self, forKey: .kpiOrder) ?? []).compactMap(BentoLayout.KPI.init(rawValue:))
        // A layout saved before blocks could be hidden shows them all.
        let hidden = (try container.decodeIfPresent([String].self, forKey: .hidden) ?? []).compactMap(Self.block(named:))
        self.init(
            columns: raw.map { $0.compactMap(Self.block(named:)) }, extraColumnWidth: extra, kpiOrder: order, hidden: Set(hidden))
    }

    /// `hidden` is written in the blocks' own order (a stable string for the gist backup) and left out when empty, so
    /// a layout with nothing hidden is saved exactly as before.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(columns, forKey: .columns)
        try container.encode(extraColumnWidth, forKey: .extraColumnWidth)
        try container.encode(kpiOrder, forKey: .kpiOrder)
        if !hidden.isEmpty {
            try container.encode(IslandBlock.allCases.filter(hidden.contains), forKey: .hidden)
        }
    }
}
