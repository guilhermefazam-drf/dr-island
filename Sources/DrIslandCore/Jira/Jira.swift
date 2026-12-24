import Foundation

public struct JiraTask: Equatable, Identifiable, Sendable {
    public enum Category: Equatable, Sendable { case todo, inProgress, done }

    public var id: String { key }
    public let key: String
    public let summary: String
    public let status: String
    public let category: Category
    public let priority: String?
    public let url: URL
    public let commentCount: Int?
    public let labels: [String]
    /// Names in the "Approvers" field (`approversField`), sorted; `nil` when the field was not returned.
    public let approvers: [String]?
    /// Display name of the assignee (nil when unassigned).
    public let assignee: String?
    /// Display names of the comments' authors, as returned with the task (nil when not returned).
    public let commentAuthors: [String]?
    /// Whether the task is in the active sprint (nil when the Sprint field was not read).
    public let inActiveSprint: Bool?
    /// Ids of the sprints the task is in (empty when the Sprint field was not read).
    public let sprintIDs: [Int]
    /// Name of the issue type as Jira returns it ("Bug", "Story"…); nil when not returned.
    public let issueType: String?
    public var kind: JiraIssueKind { JiraIssueKind(typeName: issueType) }
    /// Whether the issue carries Jira's flag (the "Impediment" in the Flagged field).
    public let isFlagged: Bool
    /// The story points estimate; nil when the site has no such field, it was not asked for, or the task is not estimated.
    public let storyPoints: Double?
    /// When the issue last changed; nil when not returned.
    public let updated: Date?
    /// The board's LexoRank (the order the team drags issues into on the board); nil when the site's Rank field was not read.
    public let rank: String?
    /// Stuck and not done: flagged in Jira, or in a status named like "Blocked", "Bloqueado" or "Impedido".
    /// Worked out once, when the task is read: the island asks for it many times per frame while it opens.
    public let isBlocked: Bool
    /// The team marks sprint goals with the label `Sprint_Goal` (any case, `-`/`_`/space tolerated).
    public var isSprintGoal: Bool {
        labels.contains { $0.lowercased().filter { $0.isLetter } == "sprintgoal" }
    }

    public init(
        key: String, summary: String, status: String, category: Category, priority: String?, url: URL, commentCount: Int? = nil,
        labels: [String] = [], approvers: [String]? = nil, assignee: String? = nil, commentAuthors: [String]? = nil,
        inActiveSprint: Bool? = nil, issueType: String? = nil, isFlagged: Bool = false, sprintIDs: [Int] = [], storyPoints: Double? = nil,
        updated: Date? = nil, rank: String? = nil
    ) {
        self.storyPoints = storyPoints
        self.updated = updated
        self.rank = rank
        self.sprintIDs = sprintIDs
        self.isFlagged = isFlagged
        self.issueType = issueType
        self.inActiveSprint = inActiveSprint
        self.commentAuthors = commentAuthors
        self.assignee = assignee
        self.commentCount = commentCount
        self.approvers = approvers
        self.labels = labels
        self.key = key; self.summary = summary; self.status = status
        self.category = category; self.priority = priority; self.url = url
        isBlocked = Self.isBlocked(status: status, category: category, isFlagged: isFlagged)
    }

    private static func isBlocked(status: String, category: Category, isFlagged: Bool) -> Bool {
        guard category != .done else { return false }
        if isFlagged { return true }
        let name = status.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        return ["block", "bloque", "imped"].contains { name.contains($0) }
    }
}

/// The kind of work behind a Jira issue type, so the list can tell bugs from features at a glance.
public enum JiraIssueKind: Equatable, Sendable {
    case bug, feature, task, epic, subtask, other

    /// Tolerant of case, accents and the Portuguese/English names the team's projects use.
    public init(typeName: String?) {
        let name = (typeName ?? "").folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
        let words = name.split { !$0.isLetter }.map(String.init)
        func has(_ any: String...) -> Bool { any.contains { name.contains($0) } }
        if has("bug", "erro", "defeito", "defect", "incident", "problema", "problem") {
            self = .bug
        } else if has("sub-task", "subtask", "subtarefa", "sub tarefa") || words == ["sub", "task"] {
            self = .subtask
        } else if has("epic") {
            self = .epic
        } else if has("story", "feature", "historia", "melhoria", "improvement", "funcionalidade") {
            self = .feature
        } else if has("task", "tarefa") {
            self = .task
        } else {
            self = .other
        }
    }
}

public struct JiraConfig: Equatable, Sendable {
    public var site: String
    public var email: String
    public var token: String
    public var jql: String
    /// Tasks waiting on (or involving) the user as approver; shown in their own block.
    public var approverJQL: String
    /// How many of the user's tasks, and of their approvals, a reading asks for (`ListLimit`).
    public var maxResults: Int

    public static let defaultJQL = "assignee = currentUser() AND statusCategory != Done ORDER BY priority DESC, updated DESC"

    /// Earlier default: `approver` is not a JQL field on this Jira (the field is the custom "Approvers", cf[10127]).
    public static let legacyApproverJQL = "approver = currentUser() AND statusCategory != Done ORDER BY updated DESC"
    /// The custom "Approvers" field of this Jira (the same one `defaultApproverJQL` filters on).
    public static let approversField = "customfield_10127"
    /// Jira's standard "Flagged" (impediment) field; a non-empty array means the issue is flagged.
    public static let flaggedField = "customfield_10006"
    public static let defaultApproverJQL = "cf[10127] = currentUser() AND statusCategory != Done ORDER BY updated DESC"

    public init(
        site: String, email: String, token: String, jql: String = JiraConfig.defaultJQL,
        approverJQL: String = JiraConfig.defaultApproverJQL, maxResults: Int = ListLimit.standard
    ) {
        self.site = site; self.email = email; self.token = token; self.jql = jql; self.approverJQL = approverJQL;
        self.maxResults = maxResults
    }

    public var isComplete: Bool { !site.trimmingCharacters(in: .whitespaces).isEmpty && !email.isEmpty && !token.isEmpty }
}

public enum JiraError: Error, Equatable {
    case notConfigured
    case invalidSite
    case unauthorized
    case rateLimited
    case http(Int)
    case network
    case invalidResponse
    /// A request that is not a plain read was about to go to Jira; the app only ever reads.
    case readOnly
}

public enum JiraOrder {
    /// Sprint goals first (unless `sprintGoalFirst` is off), then the chosen `JiraTaskSort`. Stable: ties keep the JQL's order.
    public static func sorted(_ tasks: [JiraTask], by sort: JiraTaskSort = .priority, sprintGoalFirst: Bool = true) -> [JiraTask] {
        tasks.enumerated().sorted { (a, b) in
            if sprintGoalFirst, a.element.isSprintGoal != b.element.isSprintGoal { return a.element.isSprintGoal }
            if let ordered = sort.ordered(a.element, b.element) { return ordered }
            return a.offset < b.offset
        }.map(\.element)
    }

    /// The sprint card: what is still the user's first, then what they handed on (to test, review…), each in `sorted` order.
    public static func sprintSorted(
        _ tasks: [JiraTask], me: String?, by sort: JiraTaskSort = .priority, sprintGoalFirst: Bool = true
    ) -> [JiraTask] {
        let mine = tasks.filter { me != nil && $0.assignee == me }
        let handedOn = tasks.filter { !(me != nil && $0.assignee == me) }
        return sorted(mine, by: sort, sprintGoalFirst: sprintGoalFirst) + sorted(handedOn, by: sort, sprintGoalFirst: sprintGoalFirst)
    }
}

public enum JiraParser {
    /// `sprintField`: the Sprint custom field's id; when given, each task says whether it is in an active sprint.
    /// `pointsField`: the story points field's id; when given, each task carries its estimate.
    /// `rankField`: the board's Rank field's id; when given, each task carries its board position.
    public static func parseTasks(
        _ data: Data, site: URL, sprintField: String? = nil, pointsField: String? = nil, rankField: String? = nil
    ) throws -> [JiraTask] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let issues = root["issues"] as? [[String: Any]]
        else { throw JiraError.invalidResponse }
        return issues.compactMap { issue in
            guard let key = issue["key"] as? String,
                let fields = issue["fields"] as? [String: Any],
                let summary = fields["summary"] as? String
            else { return nil }
            let status = fields["status"] as? [String: Any]
            let categoryKey = (status?["statusCategory"] as? [String: Any])?["key"] as? String
            return JiraTask(
                key: key, summary: summary,
                status: status?["name"] as? String ?? "",
                category: category(categoryKey),
                priority: (fields["priority"] as? [String: Any])?["name"] as? String,
                url: site.appendingPathComponent("browse/\(key)"),
                commentCount: (fields["comment"] as? [String: Any])?["total"] as? Int,
                labels: fields["labels"] as? [String] ?? [],
                approvers: (fields[JiraConfig.approversField] as? [[String: Any]]).map { users in
                    users.compactMap { ($0["displayName"] as? String) ?? ($0["accountId"] as? String) }.sorted()
                },
                assignee: (fields["assignee"] as? [String: Any])?["displayName"] as? String,
                commentAuthors: ((fields["comment"] as? [String: Any])?["comments"] as? [[String: Any]])?.compactMap {
                    ($0["author"] as? [String: Any])?["displayName"] as? String
                },
                inActiveSprint: sprintField.map { field in
                    ((fields[field] as? [[String: Any]]) ?? []).contains { ($0["state"] as? String)?.lowercased() == "active" }
                },
                issueType: (fields["issuetype"] as? [String: Any])?["name"] as? String,
                isFlagged: !((fields[JiraConfig.flaggedField] as? [Any]) ?? []).isEmpty,
                sprintIDs: sprintField.map { field in ((fields[field] as? [[String: Any]]) ?? []).compactMap { $0["id"] as? Int } } ?? [],
                storyPoints: pointsField.flatMap { (fields[$0] as? NSNumber)?.doubleValue },
                updated: (fields["updated"] as? String).flatMap(SprintParser.parseDate),
                rank: rankField.flatMap { fields[$0] as? String }
            )
        }
    }

    public static func parseDisplayName(_ data: Data) throws -> String {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let name = root["displayName"] as? String
        else { throw JiraError.invalidResponse }
        return name
    }

    static func category(_ key: String?) -> JiraTask.Category {
        switch key {
        case "indeterminate": return .inProgress
        case "done": return .done
        default: return .todo
        }
    }
}

public struct JiraClient: Sendable {
    // Ephemeral: no cookies or disk cache for authenticated Jira responses.
    public static let defaultSession = URLSession(configuration: .ephemeral)

    private let session: URLSession

    public init(session: URLSession = JiraClient.defaultSession) {
        self.session = session
    }

    /// Accepts "empresa.atlassian.net" or a full URL; returns `https://host[:port]`. HTTP is rejected because the token is sent as Basic auth.
    public static func normalizedSite(_ raw: String) -> URL? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if !text.contains("://") { text = "https://" + text }
        guard let components = URLComponents(string: text), components.scheme == "https",
            let host = components.host, host.contains(".")
        else { return nil }
        var base = URLComponents()
        base.scheme = "https"
        base.host = host
        base.port = components.port
        return base.url
    }

    static func authorizationHeader(email: String, token: String) -> String {
        "Basic " + Data("\(email):\(token)".utf8).base64EncodedString()
    }

    static func searchURL(site: URL, jql: String, maxResults: Int, extraFields: [String] = []) -> URL? {
        var components = URLComponents(url: site.appendingPathComponent("rest/api/3/search/jql"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "jql", value: jql),
            URLQueryItem(
                name: "fields",
                value: ([
                    "summary", "status", "priority", "issuetype", "updated", "comment", "labels", "assignee", JiraConfig.approversField,
                    JiraConfig.flaggedField,
                ] + extraFields).joined(separator: ",")),
            URLQueryItem(name: "maxResults", value: String(ListLimit.clamped(maxResults))),
        ]
        return components?.url
    }

    /// With `pointsField` (the story points field's id), each task carries its estimate.
    public func fetchTasks(
        _ config: JiraConfig, sprintField: String? = nil, pointsField: String? = nil, rankField: String? = nil
    ) async throws -> [JiraTask] {
        try await search(config, jql: config.jql, sprintField: sprintField, pointsField: pointsField, rankField: rankField)
    }

    /// The active sprint's tasks that are or were the user's: `assignee was` keeps a task in view after it moves to
    /// someone else (test, review), so its state can be followed to the end of the sprint.
    /// Only the given sprints (the teams' current ones, which may be past their end but not closed yet).
    public static func sprintTasksJQL(field: String?, sprintIDs: [Int]) -> String {
        "\(SprintJQL.field(field)) in (\(sprintIDs.map(String.init).joined(separator: ","))) AND assignee was currentUser() ORDER BY rank"
    }

    /// Always as many as a search allows: the sprint card counts its tasks, finished ones included.
    public func fetchSprintTasks(
        _ config: JiraConfig, field: String?, sprintIDs: [Int], pointsField: String? = nil, rankField: String? = nil
    ) async throws -> [JiraTask] {
        guard !sprintIDs.isEmpty else { return [] }
        return try await search(
            config, jql: Self.sprintTasksJQL(field: field, sprintIDs: sprintIDs), limit: ListLimit.most, sprintField: field,
            pointsField: pointsField, rankField: rankField)
    }

    /// The tasks where the user is an approver (`config.approverJQL`).
    /// With `sprintField`, each task says whether it is in the active sprint.
    public func fetchApprovals(
        _ config: JiraConfig, sprintField: String? = nil, pointsField: String? = nil, rankField: String? = nil
    ) async throws -> [JiraTask] {
        try await search(config, jql: config.approverJQL, sprintField: sprintField, pointsField: pointsField, rankField: rankField)
    }

    private func search(
        _ config: JiraConfig, jql: String, limit: Int? = nil, sprintField: String? = nil, pointsField: String? = nil,
        rankField: String? = nil
    ) async throws -> [JiraTask] {
        let (site, header) = try prepare(config)
        let extra = [sprintField, pointsField, rankField].compactMap { $0 }
        guard let url = Self.searchURL(site: site, jql: jql, maxResults: limit ?? config.maxResults, extraFields: extra) else {
            throw JiraError.invalidSite
        }
        let data = try await get(url, authorization: header)
        return try JiraParser.parseTasks(data, site: site, sprintField: sprintField, pointsField: pointsField, rankField: rankField)
    }

    /// Keys of the issues a JQL finds (e.g. `ApprovalRule.secondReviewJQL`); a plain search, read-only.
    /// Not cut at the user's limit: a key left out would lower its PR's approval bar.
    public func fetchKeys(_ config: JiraConfig, jql: String) async throws -> Set<String> {
        Set(try await search(config, jql: jql, limit: ListLimit.most).map(\.key))
    }

    /// Returns the account's display name; used by the settings "Testar" button.
    public func myself(_ config: JiraConfig) async throws -> String {
        let (site, header) = try prepare(config)
        let data = try await get(site.appendingPathComponent("rest/api/3/myself"), authorization: header)
        return try JiraParser.parseDisplayName(data)
    }

    func prepare(_ config: JiraConfig) throws -> (URL, String) {
        guard config.isComplete else { throw JiraError.notConfigured }
        guard let site = Self.normalizedSite(config.site) else { throw JiraError.invalidSite }
        return (site, Self.authorizationHeader(email: config.email, token: config.token))
    }

    /// Jira is read-only for this app: every request goes through `get`, which refuses anything but a bodiless GET/HEAD,
    /// and any header asking the server to treat the request as another method.
    static func requireReadOnly(_ request: URLRequest) throws {
        let method = (request.httpMethod ?? "GET").uppercased()
        guard method == "GET" || method == "HEAD", request.httpBody == nil, request.httpBodyStream == nil else {
            throw JiraError.readOnly
        }
        let overrides = ["X-HTTP-Method-Override", "X-HTTP-Method", "X-Method-Override"]
        guard overrides.allSatisfy({ request.value(forHTTPHeaderField: $0) == nil }) else { throw JiraError.readOnly }
    }

    /// `DR_ISLAND_JIRA_TRACE=1`: every Jira read is printed to stderr with its time and size (development aid; the
    /// query string is left out, it can hold JQL with names).
    static let traces = ProcessInfo.processInfo.environment["DR_ISLAND_JIRA_TRACE"] != nil

    static func trace(_ url: URL, status: Int, bytes: Int, seconds: Double) {
        let ended = Date().timeIntervalSince1970
        let line = String(
            format: "[jira] t=%.2f start=%.2f %5.0f ms %7d B %d %@\n", ended, ended - seconds, seconds * 1000, bytes, status, url.path)
        FileHandle.standardError.write(Data(line.utf8))
    }

    func get(_ url: URL, authorization: String) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue(authorization, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        try Self.requireReadOnly(request)
        let data: Data
        let response: URLResponse
        let started = Date()
        do { (data, response) = try await session.data(for: request) } catch { throw JiraError.network }
        guard let http = response as? HTTPURLResponse else { throw JiraError.invalidResponse }
        if Self.traces { Self.trace(url, status: http.statusCode, bytes: data.count, seconds: Date().timeIntervalSince(started)) }
        switch http.statusCode {
        case 200..<300: return data
        case 401, 403: throw JiraError.unauthorized
        case 429: throw JiraError.rateLimited
        default: throw JiraError.http(http.statusCode)
        }
    }
}
