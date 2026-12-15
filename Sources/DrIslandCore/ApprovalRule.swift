import Foundation

/// The approvals a PR has, as read from GitHub: how many people approved (the user included), whether CodeRabbit did,
/// and GitHub's own decision. Kept on the PR so the approval bar can be applied again when the Jira label changes.
public struct ApprovalTally: Equatable, Sendable {
    public let humans: Int
    public let codeRabbit: Bool
    public let decision: ReviewState
    /// CodeRabbit's latest verdict asks for changes.
    public let codeRabbitRejected: Bool
    /// Review threads CodeRabbit opened that are still unresolved (within the window the query asks for).
    public let codeRabbitOpenThreads: Int

    public init(humans: Int, codeRabbit: Bool, decision: ReviewState, codeRabbitRejected: Bool = false, codeRabbitOpenThreads: Int = 0) {
        self.humans = humans; self.codeRabbit = codeRabbit; self.decision = decision
        self.codeRabbitRejected = codeRabbitRejected; self.codeRabbitOpenThreads = codeRabbitOpenThreads
    }

    /// CodeRabbit asked for changes or left comments still to resolve: the row shows it in red until that is dealt with.
    public var codeRabbitFlagged: Bool { codeRabbitRejected || codeRabbitOpenThreads > 0 }

    /// A requested change always wins; approved needs CodeRabbit and `required` people; anything short of that waits.
    /// GitHub's own decision (one approval is enough there) is not trusted for "approved".
    public func review(required: Int) -> ReviewState {
        if decision == .changesRequested { return .changesRequested }
        if codeRabbit, humans >= required { return .approved }
        return decision == .approved ? .reviewRequired : decision
    }
}

/// How many people must approve a PR besides CodeRabbit: one, or two when its Jira task (matched by the key in the PR's
/// title) carries the `2nd_review` label.
public enum ApprovalRule {
    public static let secondReviewLabel = "2nd_review"
    public static let defaultHumans = 1
    public static let secondReviewHumans = 2

    public static func requiredHumans(title: String, secondReviewKeys: Set<String>) -> Int {
        JiraKeys.extract(from: title).contains { secondReviewKeys.contains($0) } ? secondReviewHumans : defaultHumans
    }

    /// The JQL for the tasks with the label (a handful: read all of them, no list of keys that Jira could reject).
    public static let secondReviewJQL = "labels = \"\(secondReviewLabel)\" ORDER BY updated DESC"

    public static func isCodeRabbit(_ login: String) -> Bool { login.lowercased().hasPrefix("coderabbit") }
}
