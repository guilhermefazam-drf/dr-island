import Foundation

/// The parts of a pull request whose change is worth telling the user about. Cached locally between runs
/// so a change that happened while the app was closed is still noticed. Holds no secrets.
public struct PRFingerprint: Codable, Equatable, Sendable {
    public var id: String
    public var ref: String  // "#123"
    public var role: PullRequest.Role
    public var ci: CIState
    public var review: ReviewState
    public var hasConflicts: Bool
    public var commentCount: Int?
    /// Comments written by the user; `nil` when stored by an older version.
    public var ownCommentCount: Int?
    /// The PR title, so an alert for a PR that already left the list (merged) can still show it; `nil` when stored by an older version.
    public var title: String?
    /// Initials of who opened it, `nil` for the user's own PRs (and when stored by an older version).
    public var authorInitials: String?
    /// Everyone already announced as approving it (lowercased), kept even after an approval is dismissed or missing
    /// from one reading (see `PullRequestDiff.fingerprints(of:keeping:)`), so each person is announced once per PR.
    /// `nil` when unknown or stored by an older version, so no alert fires.
    public var approvers: [String]?
    /// CodeRabbit's approval, its request for changes and its open threads on the user's own PRs; the PR's team state and
    /// whether it still asks for the user's review on others'; the latest commit. All `nil` when stored by an older
    /// version or unknown, so nothing is announced from them on the first reading after an update.
    public var codeRabbitApproved: Bool?
    public var codeRabbitRejected: Bool?
    public var codeRabbitThreads: Int?
    public var teamReview: ReviewState?
    public var reviewPending: Bool?
    public var headCommit: String?
    /// Last activity when it was read (`nil` when unknown or stored by an older version).
    public var updatedAt: Date?

    public init(_ pr: PullRequest) {
        updatedAt = pr.updatedAt
        approvers = pr.approvers?.map { $0.lowercased() }
        codeRabbitApproved = pr.approvalTally?.codeRabbit
        codeRabbitRejected = pr.approvalTally?.codeRabbitRejected
        codeRabbitThreads = pr.approvalTally?.codeRabbitOpenThreads
        teamReview = pr.teamReview
        reviewPending = pr.reviewPending
        headCommit = pr.headCommit
        id = pr.id
        title = pr.title
        authorInitials = Owner.label(name: pr.author, isMine: pr.isMine)
        ref = "#\(pr.number)"
        role = pr.role; ci = pr.ci; review = pr.review; hasConflicts = pr.hasConflicts; commentCount = pr.commentCount;
        ownCommentCount = pr.ownCommentCount
    }
}

public struct PRChange: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case reviewRequested, ciStarted, ciFailed, ciPassed, approved, changesRequested, conflicts, left
        /// Someone approved one of the user's PRs; `title` holds who. `approved` is the whole approval bar being met.
        case reviewApproved
        case newComment, mentioned, merged
        /// CodeRabbit asked for changes or left new comments on one of the user's PRs; `title` says which.
        case codeRabbit
        /// New commits on a PR the user already reviewed (approved or rejected).
        case newCommits
        /// A PR of the user's that was not in the previous reading.
        case prOpened
        /// Jira tasks, same channels (see `JiraDiff`).
        case jiraNew, jiraStatus, jiraComment, jiraApprovers
        /// A new Claude session started. Only ever shown in the mini island: never logged, never counted as unseen.
        case claudeSession
        /// The network dropped or came back. Mini island only, like `claudeSession`.
        case offline, online
        /// The morning briefing, announced in the mini island. Mini island only, like `claudeSession`.
        case briefing
        /// The Doutor Finanças logo shown once at launch. Mini island only, like `claudeSession`.
        case splash

        /// The source of the alert, written before its message.
        public var origin: String {
            switch self {
            case .jiraNew, .jiraStatus, .jiraComment, .jiraApprovers: return "JIRA"
            case .claudeSession: return "CLAUDE"
            case .offline, .online: return "REDE"
            case .briefing: return "RESUMO"
            case .splash: return "DR ISLAND"
            default: return "GIT"
            }
        }
    }

    /// How loud the change is; also picks its colour.
    public enum Tone: Int, Comparable, Sendable {
        case neutral = 0, success, info, warning, critical
        public static func < (a: Tone, b: Tone) -> Bool { a.rawValue < b.rawValue }
    }

    public var id: String { prID + "|" + kind.rawValue }
    public let prID: String
    public let ref: String
    public let title: String
    public let kind: Kind

    public init(prID: String, ref: String, title: String, kind: Kind) {
        self.prID = prID; self.ref = ref; self.title = title; self.kind = kind
    }

    public var tone: Tone {
        switch kind {
        case .ciFailed, .offline, .codeRabbit: return .critical
        case .changesRequested, .conflicts: return .warning
        case .reviewRequested, .ciStarted, .prOpened: return .info
        case .approved, .reviewApproved, .ciPassed: return .success
        case .left: return .neutral
        case .merged, .claudeSession, .online: return .success
        case .briefing, .splash: return .info
        case .newComment, .mentioned, .newCommits, .jiraNew, .jiraStatus, .jiraComment, .jiraApprovers: return .info
        }
    }

    /// Short text for the tag on the row.
    public var label: String {
        switch kind {
        case .reviewRequested: return "novo review"
        case .ciStarted: return "CI a correr"
        case .prOpened: return "novo PR"
        case .ciFailed: return "CI falhou"
        case .ciPassed: return "CI passou"
        case .approved: return "aprovado"
        case .reviewApproved: return "aprovou"
        case .changesRequested: return "alterações"
        case .conflicts: return "conflitos"
        case .left: return "fechado"
        case .newComment, .jiraComment: return "comentário"
        case .codeRabbit: return "CodeRabbit"
        case .newCommits: return "novos commits"
        case .jiraApprovers: return "aprovadores"
        case .claudeSession: return "nova"
        case .offline: return "offline"
        case .online: return "online"
        case .briefing: return "resumo"
        case .splash: return "olá"
        case .mentioned: return "menção"
        case .merged: return "merged"
        case .jiraNew: return "nova"
        case .jiraStatus: return title
        }
    }

    /// Where the alert comes from, shown before its text: "GIT - PR aprovado: acme#1", "JIRA - Novo comentário em A-1".
    public var message: String { "\(kind.origin) - \(body)" }

    private var body: String {
        switch kind {
        case .reviewRequested: return "Review pedido: \(ref)"
        case .ciStarted: return "CI a correr: \(ref)"
        case .prOpened: return "PR aberto: \(ref)"
        case .ciFailed: return "CI falhou: \(ref)"
        case .ciPassed: return "CI passou: \(ref)"
        case .approved: return "PR aprovado: \(ref)"
        case .reviewApproved: return title.isEmpty ? "Review aprovou \(ref)" : "\(title) aprovou \(ref)"
        case .changesRequested: return "Alterações pedidas: \(ref)"
        case .conflicts: return "Conflitos: \(ref)"
        // Someone else's PR carries who opened it; without initials (the user's own, closed without merge) it only left the list.
        case .left: return title.isEmpty ? "PR \(ref) saiu da lista" : "PR \(ref) de \(title) foi aceito"
        case .newComment: return "Novo comentário: \(ref)"
        case .codeRabbit: return "CodeRabbit \(title): \(ref)"
        case .newCommits: return "Novos commits: \(ref)"
        case .mentioned: return "Mencionado em \(ref)"
        case .merged: return title.isEmpty ? "PR merged: \(ref)" : "PR merged: \(ref) \(title)"
        case .jiraNew: return "Nova task: \(ref)"
        case .jiraStatus: return "\(ref) passou a «\(title)»"
        case .jiraComment: return "Novo comentário em \(ref)"
        case .claudeSession: return "Nova sessão do Claude iniciada"
        case .offline: return "Sem ligação à internet"
        case .online: return "Ligação restabelecida"
        case .briefing: return title
        case .splash: return "Doutor Finanças"
        case .jiraApprovers: return title.isEmpty ? "Aprovadores de \(ref) removidos" : "Aprovadores de \(ref): \(title)"
        }
    }
}

public enum PullRequestDiff {
    /// GitHub's search can list a PR some minutes after it was opened, when a reading without it was already made.
    private static let searchIndexDelay: TimeInterval = 10 * 60

    /// The new baseline. With `previous`, a PR still listed keeps everyone it was already announced as approved by,
    /// so an approval that is dismissed (a new push) or missing from one reading and then comes back is not announced again,
    /// and a PR that only fell past the read limit keeps its fingerprint for when it is back.
    public static func fingerprints(of snapshot: PullRequestSnapshot, keeping previous: [PRFingerprint]? = nil) -> [PRFingerprint] {
        let old = Dictionary((previous ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let listed = (snapshot.authored + snapshot.reviewRequested + snapshot.mentions).map { pr in
            var print = PRFingerprint(pr)
            if let now = print.approvers, let was = old[pr.id]?.approvers {
                print.approvers = was + now.filter { !was.contains($0) }
            }
            return print
        }
        let listedIDs = Set(listed.map(\.id))
        let past = (previous ?? []).filter {
            !listedIDs.contains($0.id) && !snapshot.unlistedOpenIDs.contains($0.id) && !snapshot.mergedIDs.contains($0.id)
                && isPastLimit($0, cutoffs: snapshot.cutoffs)
        }
        return listed + past.prefix(maxPastLimit)
    }

    /// How many PRs past the limit are remembered: one closed while there is never announced, so they would pile up.
    private static let maxPastLimit = 200

    /// Missing from a reading cut at the limit, and last updated no later than what the reading reached.
    private static func isPastLimit(_ print: PRFingerprint, cutoffs: [PullRequest.Role: Date]) -> Bool {
        guard let cutoff = cutoffs[print.role] else { return false }
        return print.updatedAt.map { $0 <= cutoff } ?? true
    }

    /// Changes between the cached fingerprints and a new, successful reading.
    /// `old == nil` means there is no cache yet: that reading is only the baseline and reports nothing.
    /// Every PR reports other people's new comments. The user's own PRs report being opened, CI (again after each push), review, approvals (people and
    /// CodeRabbit), CodeRabbit's comments or request for changes, and conflicts. Review requests report arrival, being
    /// asked again, new commits after the user's verdict and the team approving them.
    /// `lastReading` is when `old` was read; without it no PR is announced as just opened. `cutoffs` are that reading's: a
    /// review request it could not reach is not new when it enters the list.
    public static func changes(
        from old: [PRFingerprint]?, to snapshot: PullRequestSnapshot, since lastReading: Date? = nil,
        cutoffs: [PullRequest.Role: Date] = [:]
    ) -> [PRChange] {
        guard let old else { return [] }
        let previous = Dictionary(old.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [PRChange] = []
        var currentIDs = Set<String>()

        for pr in snapshot.authored + snapshot.reviewRequested + snapshot.mentions {
            currentIDs.insert(pr.id)
            var found: [PRChange] = []
            func change(_ kind: PRChange.Kind, title: String? = nil) {
                found.append(PRChange(prID: pr.id, ref: PRFingerprint(pr).ref, title: title ?? pr.title, kind: kind))
            }
            defer { result += found }
            guard let before = previous[pr.id] else {
                let wasPastLimit = cutoffs[pr.role].flatMap { cutoff in pr.updatedAt.map { $0 <= cutoff } } ?? false
                if pr.role == .reviewRequested, pr.reviewPending, !wasPastLimit { change(.reviewRequested) }
                if pr.role == .mentioned { change(.mentioned) }
                // Just opened: CI is often already running by the first reading that lists it, so say where it stands.
                // One opened before the last reading only entered the list (another filter or account, or it was past the
                // read limit), so it is quiet.
                if pr.role == .authored, let lastReading, let created = pr.createdAt,
                    created > lastReading.addingTimeInterval(-searchIndexDelay)
                {
                    change(.prOpened)
                    if pr.ci == .pending { change(.ciStarted) }
                    if pr.ci == .failing { change(.ciFailed) }
                    if pr.hasConflicts { change(.conflicts) }
                }
                continue
            }
            // Only other people's comments count: the user's own never raise the alert.
            let newComment =
                pr.commentCount.flatMap { now in
                    before.commentCount.map { was in
                        now - (pr.ownCommentCount ?? 0) > was - (before.ownCommentCount ?? 0)
                    }
                } ?? false

            if pr.role == .reviewRequested, before.role == .reviewRequested {
                if newComment { change(.newComment) }
                // Asked again after the user's verdict (GitHub dropped the request when they reviewed).
                if pr.reviewPending, before.reviewPending == false { change(.reviewRequested) }
                if pr.ownReview != nil, let now = pr.headCommit, let was = before.headCommit, now != was { change(.newCommits) }
                if pr.teamReview == .approved, let was = before.teamReview, was != .approved { change(.approved) }
                continue
            }
            guard pr.role == .authored, before.role == .authored else {
                if newComment { change(.newComment) }
                // A PR the user was only mentioned in that now asks for their review.
                if pr.role == .reviewRequested, pr.reviewPending { change(.reviewRequested) }
                continue
            }
            // A push starts CI over, which can finish between two readings and leave the state as it was.
            let pushed = pr.headCommit.flatMap { now in before.headCommit.map { $0 != now } } ?? false
            if pr.ci == .pending, pushed || before.ci != .pending { change(.ciStarted) }
            if pr.ci == .failing, pushed || before.ci != .failing { change(.ciFailed) }
            if pr.ci == .passing, pushed || before.ci != .passing { change(.ciPassed) }

            let tally = pr.approvalTally
            let rabbitRejected = tally?.codeRabbitRejected == true && before.codeRabbitRejected == false
            let rabbitThreads = tally.map { $0.codeRabbitOpenThreads - (before.codeRabbitThreads ?? $0.codeRabbitOpenThreads) } ?? 0
            if pr.review == .approved, before.review != .approved {
                change(.approved)
            }
            // Each new approving review (people, then CodeRabbit); when it also completes the bar, "PR aprovado" alone says it.
            else {
                var added: [String] = []
                if let now = pr.approvers, let was = before.approvers {
                    let known = Set(was)
                    added = now.filter { !known.contains($0.lowercased()) }
                }
                if tally?.codeRabbit == true, before.codeRabbitApproved == false { added.append("CodeRabbit") }
                if !added.isEmpty { change(.reviewApproved, title: added.joined(separator: ", ")) }
            }
            // CodeRabbit's own alert says it more precisely than the generic ones it would also raise.
            if pr.review == .changesRequested, before.review != .changesRequested, !rabbitRejected { change(.changesRequested) }
            if rabbitRejected {
                change(.codeRabbit, title: "pediu alterações")
            } else if rabbitThreads > 0 {
                change(.codeRabbit, title: rabbitThreads == 1 ? "deixou 1 comentário" : "deixou \(rabbitThreads) comentários")
            }
            if newComment, rabbitThreads <= 0, !rabbitRejected { change(.newComment) }
            if pr.hasConflicts, !before.hasConflicts { change(.conflicts) }
        }
        for gone in old where !currentIDs.contains(gone.id) && !snapshot.unlistedOpenIDs.contains(gone.id) && gone.role != .mentioned {
            let merged = gone.role == .authored && snapshot.mergedIDs.contains(gone.id)
            if !merged, isPastLimit(gone, cutoffs: snapshot.cutoffs) { continue }
            // A merge carries the PR title; someone else's PR that left carries who opened it.
            result.append(
                PRChange(
                    prID: gone.id, ref: gone.ref, title: (merged ? gone.title : gone.authorInitials) ?? "", kind: merged ? .merged : .left))
        }
        return result
    }
}

/// What the user chose to silence: a single PR or a whole repository, for a while or for good.
public struct PRMute: Codable, Equatable, Identifiable, Sendable {
    public var id: String { key }
    public let key: String  // "pr:<url>" or "repo:<owner/name>"
    public let label: String
    public let until: Date?  // nil = until removed

    public init(key: String, label: String, until: Date?) { self.key = key; self.label = label; self.until = until }

    public static func pr(_ pr: PullRequest, until: Date?) -> PRMute {
        PRMute(key: "pr:" + pr.id, label: "#\(pr.number)", until: until)
    }
    public static func repository(_ pr: PullRequest, until: Date?) -> PRMute {
        PRMute(key: "repo:" + pr.repository, label: pr.repository, until: until)
    }
}

public enum PRMutes {
    public static func decode(_ json: String) -> [PRMute] {
        json.data(using: .utf8).flatMap { try? JSONDecoder().decode([PRMute].self, from: $0) } ?? []
    }
    public static func encode(_ list: [PRMute]) -> String {
        (try? JSONEncoder().encode(list)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
    }

    /// Adds a mute, replacing an earlier one for the same target, and drops expired ones.
    public static func adding(_ mute: PRMute, to list: [PRMute], now: Date = Date()) -> [PRMute] {
        active(list.filter { $0.key != mute.key } + [mute], now: now)
    }
    public static func removing(key: String, from list: [PRMute]) -> [PRMute] { list.filter { $0.key != key } }
    public static func active(_ list: [PRMute], now: Date = Date()) -> [PRMute] { list.filter { $0.until.map { $0 > now } ?? true } }

    /// `prID` is the PR's URL (https://github.com/owner/repo/pull/N), which also carries its repository.
    public static func isMuted(prID: String, in list: [PRMute], now: Date = Date()) -> Bool {
        let parts = URL(string: prID)?.pathComponents.filter { $0 != "/" } ?? []
        let repo = parts.count >= 2 ? parts[0] + "/" + parts[1] : nil
        return active(list, now: now).contains { $0.key == "pr:" + prID || (repo != nil && $0.key == "repo:" + repo!) }
    }
}

/// Jira task fingerprint kept between runs, like `PRFingerprint`.
public struct JiraFingerprint: Codable, Equatable, Sendable {
    public var key: String
    public var status: String
    public var commentCount: Int?
    /// `nil` when stored by an older version, so the first reading after an update does not announce every task.
    public var approvers: [String]?
    /// Comments by the user (nil when unknown or stored by an older version).
    public var ownCommentCount: Int?
    public init(_ task: JiraTask, me: String? = nil) {
        key = task.key; status = task.status; commentCount = task.commentCount; approvers = task.approvers
        ownCommentCount = me.flatMap { me in task.commentAuthors.map { $0.filter { $0 == me }.count } }
    }
}

public enum JiraDiff {
    /// `keeping`: the earlier baseline when this reading was cut at the limit. The tasks it left out stay known, so
    /// they are not announced as new when they come back.
    public static func fingerprints(
        of tasks: [JiraTask], me: String? = nil, keeping old: [JiraFingerprint]? = nil
    ) -> [JiraFingerprint] {
        let read = Set(tasks.map(\.key))
        return tasks.map { JiraFingerprint($0, me: me) } + (old ?? []).filter { !read.contains($0.key) }.prefix(200)
    }

    /// `old == nil` is the first reading: it only becomes the baseline.
    /// `cutAt`: when the earlier reading was made, if it was cut at the limit. An unknown task not touched since was
    /// only past the limit, so it is not new.
    public static func changes(
        from old: [JiraFingerprint]?, to tasks: [JiraTask], me: String? = nil, cutAt: Date? = nil
    ) -> [PRChange] {
        guard let old else { return [] }
        let previous = Dictionary(old.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [PRChange] = []
        for task in tasks {
            func change(_ kind: PRChange.Kind, _ title: String) {
                result.append(PRChange(prID: "jira-" + task.key, ref: task.key, title: title, kind: kind))
            }
            guard let before = previous[task.key] else {
                if let cutAt, let updated = task.updated, updated <= cutAt { continue }
                change(.jiraNew, task.summary)
                continue
            }
            if task.status != before.status { change(.jiraStatus, task.status) }
            // Only other people's comments: the user's own never raise the alert.
            let mine = JiraFingerprint(task, me: me).ownCommentCount ?? 0
            if let now = task.commentCount, let was = before.commentCount, now - mine > was - (before.ownCommentCount ?? 0) {
                change(.jiraComment, task.summary)
            }
            if let now = task.approvers, let was = before.approvers, now != was { change(.jiraApprovers, now.joined(separator: ", ")) }
        }
        return result
    }
}
