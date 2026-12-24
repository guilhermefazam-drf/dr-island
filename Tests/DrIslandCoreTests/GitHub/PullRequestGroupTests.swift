import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PullRequestGroupTests {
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

    @Test func splitsPendingFromAwaitingMergeKeepingOrder() {
        let groups = PullRequestGroup.groups(of: [pr(1, review: .approved), pr(2), pr(3, review: .approved), pr(4, ci: .failing)])
        #expect(groups.map(\.kind) == [.pending, .awaitingMerge])
        #expect(groups.map { $0.prs.map(\.number) } == [[2, 4], [1, 3]])
        #expect(groups.map(\.title) == ["Pendentes de aprovação · 2", "Falta merge · 2"])
    }

    @Test func emptyGroupsAreLeftOut() {
        #expect(PullRequestGroup.groups(of: []).isEmpty)
        #expect(PullRequestGroup.groups(of: [pr(1)]).map(\.kind) == [.pending])
        #expect(PullRequestGroup.groups(of: [pr(1, review: .approved)]).map(\.kind) == [.awaitingMerge])
    }
}
