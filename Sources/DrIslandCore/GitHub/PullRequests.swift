import Foundation

public enum CIState: String, Codable, Equatable, Sendable { case passing, failing, pending, none }
public enum ReviewState: String, Codable, Equatable, Sendable { case approved, changesRequested, reviewRequired, none }

public struct PullRequest: Equatable, Identifiable, Sendable {
    public enum Role: String, Codable, Equatable, Sendable { case authored, reviewRequested, mentioned }
    public enum Attention: Int, Comparable, Sendable {
        case none = 0, warning, critical
        public static func < (a: Attention, b: Attention) -> Bool { a.rawValue < b.rawValue }
    }

    public var id: String { url.absoluteString }
    public let number: Int
    public let title: String
    public let url: URL
    public let repository: String
    public let isDraft: Bool
    public let ci: CIState
    public private(set) var review: ReviewState
    /// The PR's overall state under the approval bar (see `GitHubParser.overallReview`). For a review request `review` is the
    /// user's own verdict, which can be an approval while the others are still pending; this is what "approved" means for the PR.
    public private(set) var teamReview: ReviewState
    /// The approvals behind `teamReview` (nil when unknown, e.g. a cached or demo PR without them).
    public let approvalTally: ApprovalTally?
    /// The user's own verdict on a PR they review (then `review` is this, not the PR's); nil otherwise.
    public let ownReview: ReviewState?
    /// People who must approve besides CodeRabbit (see `ApprovalRule`).
    public private(set) var requiredHumanApprovals: Int
    /// Who opened it (their name, or their login when they have none), and whether that is the user.
    public let author: String?
    /// Comments the user wrote themselves (conversation, inline and review bodies), nil when unknown. A rise in the
    /// others' comments is what counts as a "new comment".
    public let ownCommentCount: Int?
    public let isMine: Bool
    public let hasConflicts: Bool
    /// False while GitHub is still computing mergeability (`UNKNOWN`): `hasConflicts` then says nothing either way.
    public let conflictsKnown: Bool
    public let role: Role
    /// Comments on the PR (nil when unknown); a rise is reported as a new comment.
    public let commentCount: Int?
    /// False for a PR the user already approved or rejected and that no longer asks for their review: it stays listed
    /// but is not a review request, so it never raises the "novo review" alert.
    public let reviewPending: Bool
    /// The people whose latest verdict is an approval (their name, or login when they have none; CodeRabbit and the
    /// user excluded), nil when unknown. A new one on one of the user's own PRs raises the "review aprovou" alert.
    public let approvers: [String]?
    /// The latest commit's id (nil when unknown): a new one on a PR the user already reviewed raises "novos commits".
    public let headCommit: String?
    /// When it was opened (nil when unknown), to tell a PR just opened from one that only entered the list.
    public let createdAt: Date?
    /// GitHub's last activity on it (nil when unknown): what the searches are sorted by (see `PullRequestSnapshot.cutoffs`).
    public let updatedAt: Date?

    public init(
        number: Int, title: String, url: URL, repository: String, isDraft: Bool,
        ci: CIState, review: ReviewState, hasConflicts: Bool, role: Role, commentCount: Int? = nil, conflictsKnown: Bool = true,
        reviewPending: Bool = true, teamReview: ReviewState? = nil, author: String? = nil, isMine: Bool? = nil, ownCommentCount: Int? = nil,
        unresolvedThreadCount: Int? = nil, approvers: [String]? = nil,
        approvalTally: ApprovalTally? = nil, ownReview: ReviewState? = nil, requiredHumanApprovals: Int = ApprovalRule.defaultHumans,
        headCommit: String? = nil, createdAt: Date? = nil, updatedAt: Date? = nil
    ) {
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.approvers = approvers
        self.headCommit = headCommit
        self.approvalTally = approvalTally
        self.ownReview = ownReview
        self.requiredHumanApprovals = requiredHumanApprovals
        self.ownCommentCount = ownCommentCount
        self.unresolvedThreadCount = unresolvedThreadCount
        self.author = author
        self.isMine = isMine ?? (role == .authored)
        self.teamReview = teamReview ?? review
        self.reviewPending = reviewPending
        self.commentCount = commentCount
        self.conflictsKnown = conflictsKnown
        self.number = number; self.title = title; self.url = url; self.repository = repository
        self.isDraft = isDraft; self.ci = ci; self.review = review; self.hasConflicts = hasConflicts; self.role = role
    }

    /// Review threads still open that someone else started (nil when unknown), shown as a fixed badge on the row.
    public let unresolvedThreadCount: Int?

    /// The same PR under another approval bar: `teamReview` (and `review`, unless it is the user's own verdict) recomputed.
    public func requiring(humans required: Int) -> PullRequest {
        var copy = self
        copy.requiredHumanApprovals = required
        guard let approvalTally else { return copy }
        copy.teamReview = approvalTally.review(required: required)
        if ownReview == nil { copy.review = copy.teamReview }
        return copy
    }

    /// Only the user's own PRs can "need attention"; review requests are just listed.
    public var attention: Attention {
        guard role == .authored else { return .none }
        if ci == .failing { return .critical }
        if review == .changesRequested || hasConflicts { return .warning }
        return .none
    }
}

public struct PullRequestSnapshot: Equatable, Sendable {
    public var authored: [PullRequest]
    public var reviewRequested: [PullRequest]
    /// Other people's PRs where the user was mentioned (tracked for alerts only, never listed).
    public var mentions: [PullRequest]
    /// URLs of the user's recently merged PRs, to tell "merged" from "closed" when a PR leaves the open list.
    public var mergedIDs: Set<String>
    /// Open PRs the user reviewed that are no longer listed (they approved them, or commented without being asked).
    /// They are not gone, so dropping out of the list must not be announced as "fechado".
    public var unlistedOpenIDs: Set<String>
    /// For a list whose search had more results than the limit, the oldest update it returned (the searches are sorted by
    /// it). A missing PR last updated before that is only past the limit, not closed.
    public var cutoffs: [PullRequest.Role: Date]
    public init(
        authored: [PullRequest] = [], reviewRequested: [PullRequest] = [], mentions: [PullRequest] = [], mergedIDs: Set<String> = [],
        unlistedOpenIDs: Set<String> = [], cutoffs: [PullRequest.Role: Date] = [:]
    ) {
        self.cutoffs = cutoffs
        self.unlistedOpenIDs = unlistedOpenIDs
        self.authored = authored; self.reviewRequested = reviewRequested; self.mentions = mentions; self.mergedIDs = mergedIDs
    }

    public var attention: PullRequest.Attention { authored.map(\.attention).max() ?? .none }

    /// How soon to read again while one of the user's PRs has CI running, so its result shows within half a minute.
    public static let ciRunningRefresh: TimeInterval = 30

    /// The next reading: sooner while CI runs on one of the user's PRs, else the configured interval.
    public func nextRefresh(after interval: TimeInterval) -> TimeInterval {
        authored.contains { $0.ci == .pending } ? min(interval, Self.ciRunningRefresh) : interval
    }

    /// A PR whose mergeability GitHub is still computing keeps the conflict state it had in the last reading, so it
    /// does not flip off and on (which announced "Conflitos" again each time it came back).
    public func resolvingUnknownConflicts(using old: [PRFingerprint]?) -> PullRequestSnapshot {
        guard let old else { return self }
        let previous = Dictionary(old.map { ($0.id, $0.hasConflicts) }, uniquingKeysWith: { first, _ in first })
        func fixed(_ list: [PullRequest]) -> [PullRequest] {
            list.map { pr in
                guard !pr.conflictsKnown, let was = previous[pr.id], was != pr.hasConflicts else { return pr }
                return PullRequest(
                    number: pr.number, title: pr.title, url: pr.url, repository: pr.repository, isDraft: pr.isDraft,
                    ci: pr.ci, review: pr.review, hasConflicts: was, role: pr.role, commentCount: pr.commentCount, conflictsKnown: false,
                    reviewPending: pr.reviewPending, teamReview: pr.teamReview, author: pr.author, isMine: pr.isMine,
                    ownCommentCount: pr.ownCommentCount, unresolvedThreadCount: pr.unresolvedThreadCount, approvers: pr.approvers,
                    approvalTally: pr.approvalTally, ownReview: pr.ownReview, requiredHumanApprovals: pr.requiredHumanApprovals,
                    headCommit: pr.headCommit, createdAt: pr.createdAt, updatedAt: pr.updatedAt)
            }
        }
        var copy = self
        copy.authored = fixed(authored); copy.reviewRequested = fixed(reviewRequested); copy.mentions = fixed(mentions)
        return copy
    }

    /// Every PR under the bar its Jira task asks for (`ApprovalRule`): two people with `2nd_review`, else one.
    public func requiringApprovals(secondReviewKeys: Set<String>) -> PullRequestSnapshot {
        func apply(_ list: [PullRequest]) -> [PullRequest] {
            list.map { $0.requiring(humans: ApprovalRule.requiredHumans(title: $0.title, secondReviewKeys: secondReviewKeys)) }
        }
        var copy = self
        copy.authored = apply(authored); copy.reviewRequested = apply(reviewRequested); copy.mentions = apply(mentions)
        return copy
    }

    /// GitHub's search sometimes answers `200` with an empty list for a query that has results (seen a few times in a
    /// dozen calls). A list that was not empty last time and is empty now is more likely that than every PR closing at once.
    public func looksTruncated(comparedTo old: [PRFingerprint]?) -> Bool {
        guard let old else { return false }
        // `reviewRequested` joins two searches: the PRs waiting for the user and those they already reviewed. The first is
        // looked at alone, or the second would hide that it came back empty.
        return (authored.isEmpty && old.contains { $0.role == .authored })
            || (reviewRequested.isEmpty && old.contains { $0.role == .reviewRequested })
            || (!reviewRequested.contains { $0.reviewPending } && old.contains { $0.role == .reviewRequested && $0.reviewPending == true })
    }
}

public enum GitHubParser {
    public enum ParseError: Error { case invalidJSON }

    /// Parses the `gh api graphql` response built by `GitHubClient` (aliases `authored` and `review`).
    public static func parse(_ data: Data) throws -> PullRequestSnapshot {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let payload = root["data"] as? [String: Any]
        else { throw ParseError.invalidJSON }
        let me = ((payload["viewer"] as? [String: Any])?["login"] as? String)
        let authored = pullRequests(in: payload["authored"], role: .authored, viewer: me)
        var review = pullRequests(in: payload["review"], role: .reviewRequested, reviewer: me, viewer: me)
        let requested = Set(review.map(\.id))
        // `reviewed-by` brings back the PRs GitHub dropped the request from once the user reviewed them: they stay until
        // the user approves (see `stillAwaitsMyApproval`).
        review += pullRequests(in: payload["reviewed"], role: .reviewRequested, reviewer: me, pending: false, viewer: me)
            .filter { !requested.contains($0.id) }
        let known = Set((authored + review).map(\.id))
        let merged = ((payload["merged"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []).compactMap { $0["url"] as? String }
        // «A rever» joins two searches: the later cutoff is the one below which a PR may be missing from either.
        var cutoffs: [PullRequest.Role: Date] = [:]
        cutoffs[.authored] = cutoff(of: payload["authored"])
        cutoffs[.reviewRequested] = [payload["review"], payload["reviewed"]].compactMap { cutoff(of: $0) }.max()
        return PullRequestSnapshot(
            authored: authored, reviewRequested: review,
            mentions: pullRequests(in: payload["mentions"], role: .mentioned, viewer: me).filter { !known.contains($0.id) },
            mergedIDs: Set(merged).union(ids(in: payload["authored"], state: "MERGED")),
            unlistedOpenIDs: ids(in: payload["reviewed"], state: "OPEN").subtracting(known),
            cutoffs: cutoffs
        )
    }

    /// The oldest update a search returned, when it had more results than it returned.
    private static func cutoff(of search: Any?) -> Date? {
        guard let search = search as? [String: Any], let nodes = search["nodes"] as? [[String: Any]],
            let total = search["issueCount"] as? Int, total > nodes.count
        else { return nil }
        return nodes.compactMap { ($0["updatedAt"] as? String).flatMap(SprintParser.parseDate) }.min()
    }

    /// The PRs of a search in one state. The user's own search can still list a PR merged moments ago, before the
    /// merged search does, so its `MERGED` ones are what tells "merged" from "closed" then.
    private static func ids(in search: Any?, state: String) -> Set<String> {
        let nodes = (search as? [String: Any])?["nodes"] as? [[String: Any]] ?? []
        return Set(nodes.compactMap { $0["state"] as? String == state ? $0["url"] as? String : nil })
    }

    private static func pullRequests(
        in search: Any?, role: PullRequest.Role, reviewer: String? = nil, pending: Bool = true, viewer: String? = nil
    ) -> [PullRequest] {
        guard let nodes = (search as? [String: Any])?["nodes"] as? [[String: Any]] else { return [] }
        return nodes.compactMap { node in
            // Search can also return non-PR nodes, which come back as empty objects.
            // The search index lags a few minutes behind, so a just-merged or just-closed PR can still be returned
            // by `is:open`; the PR's own `state` is live, so only OPEN ones are kept.
            if let state = node["state"] as? String, state != "OPEN" { return nil }
            // No longer requested: listed only while it still waits for the user's approval.
            if !pending, !(reviewer.map { stillAwaitsMyApproval(node, login: $0) } ?? false) { return nil }
            guard let number = node["number"] as? Int,
                let title = node["title"] as? String,
                let urlString = node["url"] as? String, let url = URL(string: urlString)
            else { return nil }
            let authorNode = node["author"] as? [String: Any]
            let login = authorNode?["login"] as? String
            let name = (authorNode?["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? login
            let repo = ((node["repository"] as? [String: Any])?["nameWithOwner"] as? String) ?? ""
            let commit = ((node["commits"] as? [String: Any])?["nodes"] as? [[String: Any]])?.first?["commit"] as? [String: Any]
            let rollup = commit?["statusCheckRollup"] as? [String: Any]
            let own = reviewer.flatMap { myReview(node, login: $0) }
            return PullRequest(
                number: number, title: title, url: url, repository: repo,
                isDraft: node["isDraft"] as? Bool ?? false,
                ci: ci(rollup?["state"] as? String),
                review: own ?? overallReview(node),
                hasConflicts: (node["mergeable"] as? String) == "CONFLICTING",
                role: role,
                commentCount: node["totalCommentsCount"] as? Int,
                conflictsKnown: (node["mergeable"] as? String).map { $0 == "CONFLICTING" || $0 == "MERGEABLE" } ?? false,
                reviewPending: pending,
                teamReview: overallReview(node),
                author: name,
                isMine: role == .authored || (viewer != nil && login?.lowercased() == viewer?.lowercased()),
                ownCommentCount: viewer.map { ownComments(in: node, login: $0) },
                unresolvedThreadCount: viewer.map { unresolvedThreads(in: node, login: $0) },
                approvers: approvers(in: node, excluding: viewer),
                approvalTally: approvalTally(node),
                ownReview: own,
                headCommit: commit?["oid"] as? String,
                createdAt: (node["createdAt"] as? String).flatMap(SprintParser.parseDate),
                updatedAt: (node["updatedAt"] as? String).flatMap(SprintParser.parseDate)
            )
        }
    }

    /// Open review threads whose first comment is not the user's (within the window the query asks for).
    static func unresolvedThreads(in node: [String: Any], login: String) -> Int {
        let threads = (node["reviewThreads"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []
        return threads.filter { thread in
            guard (thread["isResolved"] as? Bool) == false else { return false }
            let first = ((thread["comments"] as? [String: Any])?["nodes"] as? [[String: Any]])?.first
            return ((first?["author"] as? [String: Any])?["login"] as? String)?.lowercased() != login.lowercased()
        }.count
    }

    /// What `totalCommentsCount` adds up: conversation comments, inline comments and non-empty review bodies. This counts
    /// the user's share of them (within the windows the query asks for).
    static func ownComments(in node: [String: Any], login: String) -> Int {
        func nodes(_ key: String, in parent: [String: Any]) -> [[String: Any]] {
            (parent[key] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []
        }
        func isMe(_ n: [String: Any]) -> Bool { ((n["author"] as? [String: Any])?["login"] as? String)?.lowercased() == login.lowercased() }
        let conversation = nodes("comments", in: node).filter(isMe).count
        let bodies = nodes("reviews", in: node).filter { isMe($0) && !(($0["body"] as? String) ?? "").isEmpty }.count
        let inline = nodes("reviewThreads", in: node).reduce(0) { $0 + nodes("comments", in: $1).filter(isMe).count }
        return conversation + bodies + inline
    }

    /// Who approved, by the latest opinionated reviews in GitHub's order, without the user's own and without CodeRabbit
    /// (its approval is `ApprovalTally.codeRabbit`, shown by its own icon): each one's name, or their login when they have none.
    static func approvers(in node: [String: Any], excluding login: String?) -> [String] {
        let reviews = ((node["latestOpinionatedReviews"] as? [String: Any])?["nodes"] as? [[String: Any]]) ?? []
        var seen = Set<String>()
        return reviews.compactMap { review in
            let author = review["author"] as? [String: Any]
            guard (review["state"] as? String) == "APPROVED",
                let handle = author?["login"] as? String, !handle.isEmpty,
                handle.lowercased() != login?.lowercased(), !ApprovalRule.isCodeRabbit(handle),
                seen.insert(handle.lowercased()).inserted
            else { return nil }
            return (author?["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? handle
        }
    }

    /// The user's own verdict on a PR they were asked to review (nil while they have not approved or rejected it).
    static func myReview(_ node: [String: Any], login: String) -> ReviewState? {
        let reviews = ((node["latestOpinionatedReviews"] as? [String: Any])?["nodes"] as? [[String: Any]]) ?? []
        let mine = reviews.first { (($0["author"] as? [String: Any])?["login"] as? String)?.lowercased() == login.lowercased() }
        switch mine?["state"] as? String {
        case "APPROVED": return .approved
        case "CHANGES_REQUESTED": return .changesRequested
        default: return nil
        }
    }

    /// For a PR that no longer asks for the user's review: true when they requested changes, or were asked to review it
    /// and have neither approved nor rejected it (they only commented, or their review was dismissed). A comment on a
    /// PR they were never asked about does not count.
    static func stillAwaitsMyApproval(_ node: [String: Any], login: String) -> Bool {
        switch myReview(node, login: login) {
        case .approved: return false
        case .changesRequested: return true
        default: break
        }
        let events = (node["timelineItems"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []
        return events.contains {
            (($0["requestedReviewer"] as? [String: Any])?["login"] as? String)?.lowercased() == login.lowercased()
        }
    }

    static func ci(_ state: String?) -> CIState {
        switch state {
        case "SUCCESS": return .passing
        case "FAILURE", "ERROR": return .failing
        case "PENDING", "EXPECTED": return .pending
        default: return .none
        }
    }

    /// Who approved, counted: people (the user included) and CodeRabbit, with GitHub's decision, and whether CodeRabbit
    /// asked for changes or left threads still open.
    static func approvalTally(_ node: [String: Any]) -> ApprovalTally {
        let reviews = ((node["latestOpinionatedReviews"] as? [String: Any])?["nodes"] as? [[String: Any]]) ?? []
        func login(_ r: [String: Any]) -> String { ((r["author"] as? [String: Any])?["login"] as? String)?.lowercased() ?? "" }
        let approvers = Set(reviews.filter { ($0["state"] as? String) == "APPROVED" }.map(login))
        let threads = (node["reviewThreads"] as? [String: Any])?["nodes"] as? [[String: Any]] ?? []
        let rabbitThreads = threads.filter { thread in
            guard (thread["isResolved"] as? Bool) == false else { return false }
            let first = ((thread["comments"] as? [String: Any])?["nodes"] as? [[String: Any]])?.first
            return ApprovalRule.isCodeRabbit(((first?["author"] as? [String: Any])?["login"] as? String) ?? "")
        }.count
        return ApprovalTally(
            humans: approvers.filter { !ApprovalRule.isCodeRabbit($0) && !$0.isEmpty }.count,
            codeRabbit: approvers.contains(where: ApprovalRule.isCodeRabbit),
            decision: review(node["reviewDecision"] as? String),
            codeRabbitRejected: reviews.contains {
                ApprovalRule.isCodeRabbit(login($0)) && ($0["state"] as? String) == "CHANGES_REQUESTED"
            },
            codeRabbitOpenThreads: rabbitThreads)
    }

    /// The PR's state under the default bar (CodeRabbit and `ApprovalRule.defaultHumans` people); the store applies the
    /// Jira label afterwards (`PullRequestSnapshot.requiringApprovals`).
    static func overallReview(_ node: [String: Any]) -> ReviewState {
        approvalTally(node).review(required: ApprovalRule.defaultHumans)
    }

    static func review(_ decision: String?) -> ReviewState {
        switch decision {
        case "APPROVED": return .approved
        case "CHANGES_REQUESTED": return .changesRequested
        case "REVIEW_REQUIRED": return .reviewRequired
        default: return .none
        }
    }
}
