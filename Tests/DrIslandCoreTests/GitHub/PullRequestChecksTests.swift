import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PullRequestChecksTests {
    private func pr(_ ci: CIState, review: ReviewState = .reviewRequired, rabbitThreads: Int = 0, draft: Bool = false) -> PullRequest {
        PullRequest(
            number: 1, title: "x", url: URL(string: "https://github.com/a/b/pull/1")!, repository: "a/b", isDraft: draft,
            ci: ci, review: review, hasConflicts: false, role: .authored,
            approvalTally: ApprovalTally(humans: 0, codeRabbit: false, decision: review, codeRabbitOpenThreads: rabbitThreads))
    }

    @Test func followsTheCIWhateverTheReviewSays() {
        for review in [ReviewState.reviewRequired, .approved, .changesRequested] {
            #expect(PullRequestChecks(pr(.passing, review: review)) == .passing)
            #expect(PullRequestChecks(pr(.pending, review: review)) == .running)
            #expect(PullRequestChecks(pr(.failing, review: review)) == .failing)
            #expect(PullRequestChecks(pr(.none, review: review)) == .unknown)
        }
    }

    @Test func codeRabbitsOpenCommentsFailExceptOnDrafts() {
        #expect(PullRequestChecks(pr(.passing, rabbitThreads: 2)) == .failing)
        #expect(PullRequestChecks(pr(.passing, rabbitThreads: 2, draft: true)) == .passing)
    }

    @Test func aTaskShowsItsWorstPullRequest() {
        #expect(PullRequestChecks.worst(of: []) == nil)
        #expect(PullRequestChecks.worst(of: [pr(.passing), pr(.pending)]) == .running)
        #expect(PullRequestChecks.worst(of: [pr(.passing), pr(.pending), pr(.passing, rabbitThreads: 1)]) == .failing)
        #expect(PullRequestChecks.worst(of: [pr(.passing), pr(.none)]) == .unknown)
    }
}
