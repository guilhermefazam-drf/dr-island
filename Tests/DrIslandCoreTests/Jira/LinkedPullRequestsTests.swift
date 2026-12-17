import Foundation
import Testing

@testable import DrIslandCore

@Suite struct LinkedPullRequestsTests {
    private func pr(_ n: Int, _ title: String, ci: CIState = .passing, review: ReviewState = .reviewRequired) -> PullRequest {
        PullRequest(
            number: n, title: title, url: URL(string: "https://github.com/a/b/pull/\(n)")!, repository: "a/b", isDraft: false,
            ci: ci, review: review, hasConflicts: false, role: .authored)
    }

    @Test func matchesTasksByTheKeyInTheTitle() {
        let index = LinkedPullRequests.index([pr(1, "TEP-1 - a"), pr(2, "TEP-1 e TEP-2"), pr(3, "sem chave"), pr(1, "TEP-1 - a")])
        #expect(index["TEP-1"]?.map(\.number) == [1, 2])
        #expect(index["TEP-2"]?.map(\.number) == [2])
        #expect(index["TEP-10"] == nil)
    }

    @Test func aTaskShowsItsWorstPullRequest() {
        #expect(LinkedPullRequests.state(of: []) == nil)
        #expect(LinkedPullRequests.state(of: [pr(1, "x", review: .approved)]) == .approved)
        #expect(LinkedPullRequests.state(of: [pr(1, "x", review: .approved), pr(2, "y", ci: .failing)]) == .ciFailed)
        #expect(LinkedPullRequests.state(of: [pr(1, "x", ci: .pending), pr(2, "y")]) == .ciRunning)
        #expect(LinkedPullRequests.state(of: [pr(1, "x", review: .changesRequested)]) == .changesRequested)
    }
}
