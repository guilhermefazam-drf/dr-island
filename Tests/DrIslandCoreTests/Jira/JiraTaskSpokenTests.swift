import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JiraTaskSpokenTests {
    private func task(status: String = "Em curso", labels: [String] = [], flagged: Bool = false, priority: String? = nil) -> JiraTask {
        JiraTask(
            key: "APP-512", summary: "Simulador", status: status, category: .inProgress, priority: priority,
            url: URL(string: "https://exemplo.atlassian.net/browse/APP-512")!, labels: labels, assignee: "Ana Nunes", issueType: "Story",
            isFlagged: flagged, storyPoints: 5)
    }

    @Test func saysWhatTheRowShows() {
        #expect(
            task(priority: "High").spoken(change: nil, linked: [])
                == "APP-512, Simulador, Story, Em curso, prioridade High, 5 pts, de Ana Nunes")
    }

    @Test func startsWithWhatNeedsAttention() {
        #expect(task(flagged: true).spoken(change: nil, linked: []).hasPrefix("Bloqueada, APP-512"))
        #expect(task(labels: ["Sprint_Goal"]).spoken(change: nil, linked: []).hasPrefix("Sprint goal, APP-512"))
        let change = PRChange(prID: "APP-512", ref: "APP-512", title: "Em curso", kind: .jiraStatus)
        #expect(task().spoken(change: change, linked: []).hasPrefix("novo estado, APP-512"))
    }

    @Test func namesTheLinkedPRsWithTheirState() {
        let pr = PullRequest(
            number: 7, title: "APP-512", url: URL(string: "https://github.com/a/b/pull/7")!, repository: "a/b", isDraft: false,
            ci: .failing,
            review: .none, hasConflicts: false, role: .authored)
        #expect(task().spoken(change: nil, linked: [pr]).contains("PR 7: CI falhou"))
    }
}
