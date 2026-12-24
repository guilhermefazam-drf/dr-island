import Testing

@testable import DrIslandCore

@Suite struct ListLimitTests {
    @Test func staysBetweenOneAndFifty() {
        #expect([-3, 0, 1, 2, 50, 500].map(ListLimit.clamped) == [1, 1, 1, 2, 50, 50])
    }

    @Test func isTenByDefaultForPRsAndTasks() {
        #expect(GitHubClient.arguments(for: .init()).contains("n=10"))
        #expect(JiraConfig(site: "x", email: "x", token: "x").maxResults == 10)
    }
}
