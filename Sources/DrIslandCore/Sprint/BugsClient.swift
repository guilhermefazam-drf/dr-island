import Foundation

/// Reading the bugs of a board from Jira: only GETs, through `JiraClient.get`. The board's own filter sets the scope (a
/// stream such as «Clínica» is one board of a project shared with other streams), so the queries only add the bug types
/// and the dates. A bug counts as resolved by its status category («Concluído»), not by the resolution field: DF's
/// workflow moves bugs to «Released» or «Correção Online» without setting a resolution.
enum BugsRequests {
    /// Bugs opened or resolved in the last weeks (a week more than shown, so the first one is complete).
    static func recentJQL(typeIDs: [String], weeks: Int) -> String {
        let since = "-\(weeks + 1)w"
        return
            "issuetype in (\(typeIDs.joined(separator: ","))) AND (created >= \(since) OR resolved >= \(since) OR (statusCategory = Done AND statusCategoryChangedDate >= \(since)))"
    }

    static func openJQL(typeIDs: [String]) -> String {
        "issuetype in (\(typeIDs.joined(separator: ","))) AND statusCategory != Done"
    }

    /// `GET /rest/agile/1.0/board/{id}/issue`: the board's issues that also match `jql`, with the exact `total`.
    static func boardIssuesURL(site: URL, boardID: Int, jql: String, startAt: Int, maxResults: Int) -> URL? {
        var components = URLComponents(
            url: site.appendingPathComponent("rest/agile/1.0/board/\(boardID)/issue"), resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "jql", value: jql),
            URLQueryItem(name: "fields", value: "created,resolutiondate,status,statuscategorychangedate"),
            URLQueryItem(name: "startAt", value: String(startAt)),
            URLQueryItem(name: "maxResults", value: String(maxResults)),
        ]
        return components?.url
    }

    static func issueTypesURL(site: URL) -> URL { site.appendingPathComponent("rest/api/3/issuetype") }
}

enum BugsParser {
    /// Ids of the issue types that are bugs ("Bug", "Problema", "Erro"…), by the same rule the task rows use.
    static func bugTypeIDs(_ data: Data) -> [String]? {
        guard let types = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { return nil }
        return types.compactMap { type in
            guard let id = type["id"] as? String, let name = type["name"] as? String,
                type["subtask"] as? Bool != true, JiraIssueKind(typeName: name) == .bug
            else { return nil }
            return id
        }
    }

    /// How many issues the whole search matches (a board search's `total`).
    static func total(_ data: Data) -> Int? {
        ((try? JSONSerialization.jsonObject(with: data)) as? [String: Any])?["total"] as? Int
    }

    /// When a bug was resolved: only while its status is in the «done» category (a reopened bug is open again), dated by
    /// the resolution or, when the workflow sets none, by the move into that category. Without a status in the reply,
    /// the resolution date alone.
    static func resolvedDate(_ fields: [String: Any]) -> Date? {
        let resolution = (fields["resolutiondate"] as? String).flatMap(SprintParser.parseDate)
        guard let status = fields["status"] as? [String: Any] else { return resolution }
        guard ((status["statusCategory"] as? [String: Any])?["key"] as? String) == "done" else { return nil }
        return resolution ?? (fields["statuscategorychangedate"] as? String).flatMap(SprintParser.parseDate)
    }

    /// The bugs of one page of a search (those without a readable creation date are skipped).
    static func records(_ data: Data) -> [BugRecord]? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
            let issues = root["issues"] as? [[String: Any]]
        else { return nil }
        return issues.compactMap { issue in
            guard let key = issue["key"] as? String, let fields = issue["fields"] as? [String: Any],
                let created = (fields["created"] as? String).flatMap(SprintParser.parseDate)
            else { return nil }
            return BugRecord(key: key, created: created, resolved: resolvedDate(fields))
        }
    }
}

extension JiraClient {
    /// The bugs of board `boardID` opened or resolved in the last `weeks` (up to 500) and exactly how many are open now.
    public func fetchBugs(
        _ config: JiraConfig, boardID: Int, weeks: Int = BugFlow.defaultWeeks
    ) async throws -> (recent: [BugRecord], openCount: Int) {
        let (site, header) = try prepare(config)
        guard let typeIDs = BugsParser.bugTypeIDs(try await get(BugsRequests.issueTypesURL(site: site), authorization: header)) else {
            throw JiraError.invalidResponse
        }
        guard !typeIDs.isEmpty else { return ([], 0) }

        let pageSize = 100
        var recent: [BugRecord] = []
        for page in 0..<5 {
            guard
                let url = BugsRequests.boardIssuesURL(
                    site: site, boardID: boardID, jql: BugsRequests.recentJQL(typeIDs: typeIDs, weeks: weeks),
                    startAt: page * pageSize, maxResults: pageSize)
            else { throw JiraError.invalidSite }
            let data = try await get(url, authorization: header)
            guard let records = BugsParser.records(data) else { throw JiraError.invalidResponse }
            recent += records
            if records.isEmpty || (page + 1) * pageSize >= (BugsParser.total(data) ?? 0) { break }
        }
        // Only the count: no issue comes back, just the exact total.
        guard
            let url = BugsRequests.boardIssuesURL(
                site: site, boardID: boardID, jql: BugsRequests.openJQL(typeIDs: typeIDs), startAt: 0, maxResults: 0),
            let open = BugsParser.total(try await get(url, authorization: header))
        else { throw JiraError.invalidResponse }
        return (recent, open)
    }
}
