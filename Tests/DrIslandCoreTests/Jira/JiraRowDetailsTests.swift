import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JiraRowDetailsTests {
    private func task(flagged: Bool = false, priority: String? = "High", points: Double? = 5) -> JiraTask {
        JiraTask(
            key: "APP-512", summary: "Simulador", status: "Em curso", category: .inProgress, priority: priority,
            url: URL(string: "https://exemplo.atlassian.net/browse/APP-512")!, labels: [], assignee: "Ana Nunes", issueType: "Story",
            isFlagged: flagged, storyPoints: points)
    }
    private let all = JiraRowOptions(Set(JiraRowOptions.Element.allCases))

    @Test func theDetailsLineStartsWithTheKeyAndEndsWithTheStatus() {
        #expect(all.details(for: task(), hasPullRequest: true) == [.key, .points, .pullRequest, .priority, .status])
    }

    @Test func leavesOutWhatTheTaskDoesNotHave() {
        #expect(all.details(for: task(priority: nil, points: nil), hasPullRequest: false) == [.key, .status])
    }

    @Test func aBlockedTaskHasNoStatusBecauseTheIconSaysIt() {
        #expect(!all.details(for: task(flagged: true), hasPullRequest: false).contains(.status))
    }

    @Test func leavesOutWhatTheSettingsHide() {
        #expect(JiraRowOptions([.icon, .points, .avatar]).details(for: task(), hasPullRequest: true) == [.points])
        #expect(JiraRowOptions([.icon, .avatar]).details(for: task(), hasPullRequest: true).isEmpty)
    }
}
