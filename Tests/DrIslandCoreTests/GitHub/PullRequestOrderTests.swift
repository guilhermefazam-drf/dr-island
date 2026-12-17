import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PullRequestOrderTests {
    private func pr(
        _ n: Int, ci: CIState = .passing, review: ReviewState = .reviewRequired, draft: Bool = false,
        conflicts: Bool = false, role: PullRequest.Role = .authored, teamReview: ReviewState? = nil
    ) -> PullRequest {
        PullRequest(
            number: n, title: "PR \(n)", url: URL(string: "https://github.com/a/b/pull/\(n)")!, repository: "a/b", isDraft: draft,
            ci: ci, review: review, hasConflicts: conflicts, role: role, teamReview: teamReview)
    }

    @Test func onlyApprovedPRsWithNothingInTheWayAwaitMerge() {
        #expect(pr(1, review: .approved).awaitsMerge)
        #expect(!pr(1).awaitsMerge)
        #expect(!pr(1, review: .approved, draft: true).awaitsMerge)
        #expect(!pr(1, ci: .failing, review: .approved).awaitsMerge)
        #expect(!pr(1, review: .approved, conflicts: true).awaitsMerge)
        #expect(pr(1, review: .approved, role: .reviewRequested, teamReview: .approved).awaitsMerge)
        #expect(!pr(1, review: .approved, role: .reviewRequested, teamReview: .reviewRequired).awaitsMerge)
    }

    @Test func prsAwaitingMergeGoLastKeepingOrder() {
        let list = [pr(1, review: .approved), pr(2), pr(3, review: .approved), pr(4, ci: .failing)]
        #expect(PullRequestOrder.mergeLast(list).map(\.number) == [2, 4, 1, 3])
    }
}
