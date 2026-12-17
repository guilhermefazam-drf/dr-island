import Foundation

public extension PullRequest {
    /// Approved under the team's bar with nothing else in the way, so only the merge is left: the row's «falta merge».
    /// Own PRs: not a draft, and no failing CI, conflicts or changes requested (those win). Reviews: the user approved too.
    var awaitsMerge: Bool {
        guard teamReview == .approved else { return false }
        if role == .reviewRequested { return review == .approved }
        return !isDraft && ci != .failing && !hasConflicts && review != .changesRequested
    }
}

public enum PullRequestOrder {
    /// PRs that only wait for the merge go to the end; the rest keep their order (stable).
    public static func mergeLast(_ prs: [PullRequest]) -> [PullRequest] {
        prs.filter { !$0.awaitsMerge } + prs.filter(\.awaitsMerge)
    }
}
