import Testing

@testable import DrIslandCore

@Suite struct PeekRouteTests {
    private let jira = PRChange(prID: "jira-TEP-1", ref: "TEP-1", title: "Task", kind: .jiraComment)
    private let splash = PRChange(prID: "splash", ref: "", title: "", kind: .splash)

    private func route(
        _ changes: [PRChange], expanded: Bool = false, previewing: Bool = false,
        fullscreen: Bool = false, overFullscreen: Bool = false
    ) -> PeekRoute {
        PeekRoute.route(changes, expanded: expanded, previewing: previewing, fullscreen: fullscreen, peekOverFullscreen: overFullscreen)
    }

    @Test func closedIslandShowsTheMiniIsland() {
        #expect(route([jira]) == .show)
    }

    @Test func openIslandShowsTheAlertInsideItInsteadOfHoldingIt() {
        #expect(route([jira], expanded: true) == .insideOpenIsland)
        #expect(route([jira], expanded: true, fullscreen: true) == .insideOpenIsland)
        #expect(route([splash], expanded: true) == .drop)
    }

    @Test func fullScreenHoldsUnlessAllowed() {
        #expect(route([jira], fullscreen: true) == .hold)
        #expect(route([jira], fullscreen: true, overFullscreen: true) == .show)
        #expect(route([splash], fullscreen: true) == .drop)
    }

    @Test func settingsPreviewHolds() {
        #expect(route([jira], expanded: true, previewing: true) == .hold)
        #expect(route([], expanded: true) == .drop)
    }

    @Test func mergeKeepsOneRowPerAlertNewestLast() {
        let other = PRChange(prID: "jira-TEP-2", ref: "TEP-2", title: "Other", kind: .jiraStatus)
        let merged = PeekRoute.merge([jira, other], [jira], limit: 4)
        #expect(merged.map(\.id) == [other.id, jira.id])
        #expect(PeekRoute.merge([jira], [other], limit: 1).map(\.id) == [other.id])
    }
}
