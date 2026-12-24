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

    @Test func theTipSaysWhereTheReviewStands() {
        func label(_ pr: PullRequest) -> String? { LinkedPullRequests.State(pr).reviewLabel }
        #expect(label(pr(1, "x")) == "à espera de review")
        #expect(label(pr(1, "x", review: .approved)) == "aprovado, falta merge")
        #expect(label(pr(1, "x", review: .changesRequested)) == "alterações pedidas")
        // The CI's own text already says these.
        #expect(label(pr(1, "x", ci: .failing)) == nil && label(pr(1, "x", ci: .pending)) == nil)
    }
}
