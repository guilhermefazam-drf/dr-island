import Foundation

public extension PullRequest {
    /// Approved under the team's bar with nothing else in the way, so only the merge is left: the group «Falta merge».
    /// Own PRs: not a draft, and no failing CI, conflicts or changes requested (those win). Reviews: the user approved too.
    var awaitsMerge: Bool {
        guard teamReview == .approved else { return false }
        if role == .reviewRequested { return review == .approved }
        return !isDraft && ci != .failing && !hasConflicts && review != .changesRequested
    }
}

/// The PRs of a list that wait for the same thing: an approval (or a fix), or only the merge.
public struct PullRequestGroup: Equatable, Sendable {
    public enum Kind: String, CaseIterable, Sendable { case pending, awaitingMerge }

    public let kind: Kind
    public let prs: [PullRequest]

    public var title: String {
        switch kind {
        case .pending: "Pendentes de aprovação · \(prs.count)"
        case .awaitingMerge: "Falta merge · \(prs.count)"
        }
    }

    /// The pending ones first, then those that only wait for the merge; each keeps the list's order, and an empty group
    /// is left out.
    public static func groups(of prs: [PullRequest]) -> [PullRequestGroup] {
        Kind.allCases
            .map { kind in PullRequestGroup(kind: kind, prs: prs.filter { $0.awaitsMerge == (kind == .awaitingMerge) }) }
            .filter { !$0.prs.isEmpty }
    }
}
