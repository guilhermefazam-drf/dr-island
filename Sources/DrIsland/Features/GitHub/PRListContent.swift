import DrIslandCore

/// The rows of one list of the Git card: its groups («Pendentes de aprovação», «Falta merge») and the notes around them.
struct PRListContent {
    struct Group: Identifiable {
        let kind: PullRequestGroup.Kind
        let title: String
        let rows: [PRRow]
        var id: PullRequestGroup.Kind { kind }
    }

    /// Above the groups: how old the list is, or why there is none.
    var notes: [PRRow] = []
    var groups: [Group] = []
    /// PRs left out by the limit («+N não listados»).
    var unlisted = 0

    var isEmpty: Bool { notes.isEmpty && groups.isEmpty }
    var rowCount: Int { untitledCount + groups.reduce(0) { $0 + $1.rows.count } }

    func height(_ metrics: IslandMetrics) -> Double {
        metrics.listCard(untitled: untitledCount, sections: groups.map(\.rows.count))
    }

    private var untitledCount: Int { notes.count + (unlisted > 0 ? 1 : 0) }
}
