import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintMetricsClientTests {
    private let site = URL(string: "https://x.atlassian.net")!

    @Test func boardSprintsURLAsksForActiveAndClosed() throws {
        let url = try #require(SprintMetricsRequests.boardSprintsURL(site: site, boardID: 483, startAt: 0))
        let text = url.absoluteString
        #expect(text.contains("rest/agile/1.0/board/483/sprint"))
        #expect(text.contains("state=active,closed"))
        #expect(text.contains("startAt=0"))
    }

    @Test func issuesJQLFiltersBySprintId() {
        #expect(
            SprintMetricsRequests.sprintIssuesJQL(sprintField: "customfield_10000", sprintID: 7648)
                == "cf[10000] = 7648 ORDER BY created ASC")
    }

    @Test func issuesURLExpandsChangelogAndAsksForTheFields() throws {
        let url = try #require(
            SprintMetricsRequests.sprintIssuesURL(
                site: site, sprintID: 7648, sprintField: "customfield_10000", pointsField: "customfield_10016", pageToken: nil))
        let items = Dictionary(
            uniqueKeysWithValues: (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? [])
                .map { ($0.name, $0.value ?? "") })
        #expect(url.absoluteString.contains("rest/api/3/search/jql"))
        #expect(items["expand"] == "changelog")
        let fields = Set((items["fields"] ?? "").split(separator: ",").map(String.init))
        for field in [
            "status", "issuetype", "created", "resolutiondate", JiraConfig.flaggedField, "customfield_10016", "customfield_10000",
        ] {
            #expect(fields.contains(field), "missing \(field)")
        }
        #expect(items["nextPageToken"] == nil)

        let next = try #require(
            SprintMetricsRequests.sprintIssuesURL(
                site: site, sprintID: 7648, sprintField: "customfield_10000", pointsField: nil, pageToken: "abc"))
        #expect(next.absoluteString.contains("nextPageToken=abc"))
    }

    @Test func changelogURLPagesByStartAt() throws {
        let url = try #require(SprintMetricsRequests.changelogURL(site: site, key: "TEP-1", startAt: 100))
        #expect(url.absoluteString.contains("rest/api/3/issue/TEP-1/changelog"))
        #expect(url.absoluteString.contains("startAt=100"))
    }

    @Test func parsesSprintsPage() throws {
        let json = """
            {"isLast": true, "values": [
              {"id": 1, "name": "Sprint 1", "state": "closed", "startDate": "2026-09-01T09:00:00.000Z",
               "endDate": "2026-09-14T09:00:00.000Z", "completeDate": "2026-09-14T10:00:00.000Z", "originBoardId": 483},
              {"id": 2, "name": "Sprint 2", "state": "active", "startDate": "2026-09-15T09:00:00.000Z",
               "endDate": "2026-09-28T09:00:00.000Z", "originBoardId": 483},
              {"id": 3, "name": "Sprint 3", "state": "future", "originBoardId": 483}
            ]}
            """
        let page = try #require(SprintMetricsParser.sprintsPage(Data(json.utf8), boardID: 483))
        #expect(page.isLast)
        #expect(page.sprints.map(\.id) == [1, 2, 3])
        #expect(page.sprints[0].boardID == 483)
        #expect(page.sprints[0].start == SprintParser.parseDate("2026-09-01T09:00:00.000Z"))
        #expect(page.sprints[0].completedAt == SprintParser.parseDate("2026-09-14T10:00:00.000Z"))
        #expect(page.sprints[1].completedAt == nil)
        #expect(page.sprints[2].start == nil)
        #expect(page.sprints[2].state == "future")
    }

    @Test func sortsSprintsByStartDescendingUndatedLast() {
        let d = { (s: String) in SprintParser.parseDate(s) }
        let sprints = [
            SprintRecord(id: 3, name: "c", boardID: 1, start: nil, end: nil, state: "future", completedAt: nil),
            SprintRecord(id: 1, name: "a", boardID: 1, start: d("2026-09-01T09:00:00.000Z"), end: nil, state: "closed", completedAt: nil),
            SprintRecord(id: 2, name: "b", boardID: 1, start: d("2026-09-15T09:00:00.000Z"), end: nil, state: "active", completedAt: nil),
        ]
        #expect(SprintMetricsParser.sortedNewestFirst(sprints).map(\.id) == [2, 1, 3])
    }

    @Test func findsThePointsFieldByName() throws {
        let json = """
            [{"id": "customfield_10020", "name": "Sprint"},
             {"id": "customfield_10016", "name": "Story point estimate"},
             {"id": "customfield_10028", "name": "Story Points"}]
            """
        let field = try #require(SprintMetricsParser.pointsField(Data(json.utf8)))
        #expect(field.id == "customfield_10028")
        #expect(field.name == "Story Points")
        let fallback = try #require(
            SprintMetricsParser.pointsField(Data(#"[{"id": "customfield_10016", "name": "Story point estimate"}]"#.utf8)))
        #expect(fallback.id == "customfield_10016")
        #expect(SprintMetricsParser.pointsField(Data(#"[{"id": "a", "name": "Other"}]"#.utf8)) == nil)
    }

    @Test func parsesStatusCategories() throws {
        let json = """
            [{"id": "3", "name": "Em Progresso", "statusCategory": {"key": "indeterminate"}},
             {"id": "10001", "name": "Done", "statusCategory": {"key": "done"}},
             {"id": "1", "name": "Por Fazer", "statusCategory": {"key": "new"}}]
            """
        let map = try #require(SprintMetricsParser.statusCategories(Data(json.utf8)))
        #expect(map == ["3": "indeterminate", "10001": "done", "1": "new"])
    }

    @Test func parsesAChangelogPage() throws {
        let json = #"{"isLast": false, "values": [{"id": "1", "created": "2026-09-02T09:00:00.000+0000", "items": []}]}"#
        let page = try #require(SprintMetricsParser.changelogPage(Data(json.utf8)))
        #expect(page.isLast == false)
        #expect(page.histories.count == 1)
    }

    @Test func completesATruncatedChangelog() {
        let initial: [[String: Any]] = [["id": "1", "created": "a"], ["id": "2", "created": "b"]]
        let pages: [[[String: Any]]] = [[["id": "2", "created": "b"], ["id": "3", "created": "c"]], [["id": "4", "created": "d"]]]
        let merged = mergeChangelogPages(initial: initial, pages: pages)
        #expect(merged.compactMap { $0["id"] as? String } == ["1", "2", "3", "4"])
    }
}

/// Answers the management reads by URL substring and records them (its own class, so this suite does not share state
/// with the other Jira stubs while the suites run in parallel).
final class SprintMetricsStubProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var routes: [(match: String, status: Int, body: String)] = []
    nonisolated(unsafe) static var requests: [URLRequest] = []

    static func reset() { routes = []; requests = [] }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.requests.append(request)
        let absolute = request.url!.absoluteString.removingPercentEncoding ?? request.url!.absoluteString
        let route = Self.routes.first { absolute.contains($0.match) }
        let response = HTTPURLResponse(url: request.url!, statusCode: route?.status ?? 404, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data((route?.body ?? "{}").utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

/// The `JiraClient` reads behind the «Gestão» page, run against a stubbed session.
@Suite(.serialized) struct SprintMetricsFetchTests {
    private let config = JiraConfig(site: "acme.atlassian.net", email: "ana@acme.com", token: "secret")
    private let sprint = SprintRecord(id: 7, name: "S7", boardID: 9, start: nil, end: nil, state: "active", completedAt: nil)
    private let statuses =
        #"[{"id":"1","name":"Por fazer","statusCategory":{"key":"new"}},{"id":"2","name":"Em curso","statusCategory":{"key":"indeterminate"}},{"id":"3"}]"#
    private let fields = """
        [{"id":"customfield_10020","name":"Sprint","schema":{"custom":"com.pyxis.greenhopper.jira:gh-sprint"}},
         {"id":"customfield_10016","name":"Story Points"},
         {"id":"customfield_10019","name":"Rank","schema":{"custom":"com.pyxis.greenhopper.jira:gh-lexo-rank"}}]
        """

    private func client() -> JiraClient {
        SprintMetricsStubProtocol.reset()
        let session = URLSessionConfiguration.ephemeral
        session.protocolClasses = [SprintMetricsStubProtocol.self]
        return JiraClient(session: URLSession(configuration: session))
    }

    private var everyRequestWasAGet: Bool {
        SprintMetricsStubProtocol.requests.allSatisfy { ($0.httpMethod ?? "GET") == "GET" && $0.httpBody == nil }
    }

    @Test func boardSprintsArePagedAndSortedNewestFirst() async throws {
        let jira = client()
        SprintMetricsStubProtocol.routes = [
            (
                "startAt=0", 200,
                #"{"isLast":false,"values":[{"id":1,"name":"S1","state":"CLOSED","startDate":"2026-09-01T08:00:00.000Z"},{"id":2,"name":"S2","state":"active","startDate":"2026-09-15T08:00:00.000Z"}]}"#
            ),
            ("startAt=2", 200, #"{"isLast":true,"values":[{"id":3,"name":"Futuro","state":"future"}]}"#),
        ]
        let sprints = try await jira.fetchBoardSprints(config, boardID: 9)
        #expect(sprints.map(\.id) == [2, 1, 3])
        #expect(sprints.allSatisfy { $0.boardID == 9 })
        #expect(sprints[1].state == "closed")
        #expect(SprintMetricsStubProtocol.requests.count == 2)
        #expect(everyRequestWasAGet)
    }

    @Test func anEmptySprintPageStopsThePaging() async throws {
        let jira = client()
        SprintMetricsStubProtocol.routes = [("board/9/sprint", 200, #"{"isLast":false,"values":[]}"#)]
        #expect(try await jira.fetchBoardSprints(config, boardID: 9).isEmpty)
        #expect(SprintMetricsStubProtocol.requests.count == 1)
    }

    @Test func anUnreadableSprintPageIsAnInvalidResponse() async {
        let jira = client()
        SprintMetricsStubProtocol.routes = [("board/9/sprint", 200, #"{"oops":true}"#)]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchBoardSprints(config, boardID: 9) }
    }

    @Test func fieldIDsComeFromOneReadOfTheFields() async throws {
        let jira = client()
        SprintMetricsStubProtocol.routes = [("rest/api/3/field", 200, fields)]
        let ids = try await jira.fetchFieldIDs(config)
        #expect(ids.sprint == "customfield_10020")
        #expect(ids.points?.id == "customfield_10016" && ids.points?.name == "Story Points")
        #expect(ids.rank == "customfield_10019")
        let points = try await jira.fetchPointsField(config)
        #expect(points?.id == "customfield_10016")
        #expect(SprintMetricsStubProtocol.requests.count == 2)
        #expect(everyRequestWasAGet)
    }

    @Test func aFieldsReplyThatIsNotAListIsAnInvalidResponse() async {
        let jira = client()
        SprintMetricsStubProtocol.routes = [("rest/api/3/field", 200, #"{"errorMessages":[]}"#)]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchFieldIDs(config) }
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchPointsField(config) }
    }

    @Test func statusesGiveCategoriesAndNames() async throws {
        let jira = client()
        SprintMetricsStubProtocol.routes = [("rest/api/3/status", 200, statuses)]
        #expect(try await jira.fetchStatusCategories(config) == ["1": "new", "2": "indeterminate"])
        let both = try await jira.fetchStatuses(config)
        #expect(both.categories == ["1": "new", "2": "indeterminate"])
        #expect(both.names == ["1": "Por fazer", "2": "Em curso"])

        SprintMetricsStubProtocol.routes = [("rest/api/3/status", 200, "{}")]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchStatusCategories(config) }
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchStatuses(config) }
    }

    @Test func statusNamesSkipStatusesWithoutAName() throws {
        let names = try #require(SprintMetricsParser.statusNames(Data(statuses.utf8)))
        #expect(names == ["1": "Por fazer", "2": "Em curso"])
        #expect(SprintMetricsParser.statusNames(Data("{}".utf8)) == nil)
    }

    @Test func snapshotCompletesTruncatedChangelogsAndReadsTheStatuses() async throws {
        let jira = client()
        let one =
            #"{"id":"%@","created":"2026-10-15T09:30:00.000+0000","items":[{"field":"status","fieldId":"status","from":"1","to":"2"}]}"#
        let issues = """
            {"issues":[
              {"key":"A-1","fields":{"status":{"name":"Em curso","id":"2"},"issuetype":{"name":"Task"},"customfield_10016":3,
                "created":"2026-10-12T08:00:00.000+0000","resolutiondate":null},
               "changelog":{"total":2,"histories":[\(one.replacingOccurrences(of: "%@", with: "1"))]}},
              {"key":"A-2","fields":{"status":{"name":"Por fazer","id":"1"},"issuetype":{"name":"Bug"},
                "created":"2026-10-13T08:00:00.000+0000","resolutiondate":null},
               "changelog":{"total":0,"histories":[]}}
            ]}
            """
        let changelog =
            #"{"isLast":true,"values":["# + one.replacingOccurrences(of: "%@", with: "1") + ","
            + one.replacingOccurrences(of: "%@", with: "2").replacingOccurrences(of: "10-15", with: "10-16") + "]}"
        SprintMetricsStubProtocol.routes = [
            ("search/jql", 200, issues),
            ("issue/A-1/changelog", 200, changelog),
            ("rest/api/3/status", 200, statuses),
        ]
        let snapshot = try await jira.fetchSprintSnapshot(
            config, sprint: sprint, sprintField: "customfield_10020", points: ("customfield_10016", "Story Points"))
        #expect(snapshot.sprint == sprint)
        #expect(snapshot.issues.map(\.key) == ["A-1", "A-2"])
        #expect(snapshot.issues[0].events.count == 2)
        #expect(snapshot.issues[0].points == 3)
        #expect(snapshot.statusCategories == ["1": "new", "2": "indeterminate"])
        #expect(snapshot.statusNames == ["1": "Por fazer", "2": "Em curso"])
        let paths = SprintMetricsStubProtocol.requests.compactMap { $0.url?.path }
        #expect(paths.filter { $0.hasSuffix("/changelog") } == ["/rest/api/3/issue/A-1/changelog"])
        #expect(everyRequestWasAGet)
    }

    @Test func knownStatusesSaveTheStatusRead() async throws {
        let jira = client()
        SprintMetricsStubProtocol.routes = [
            ("nextPageToken=p2", 200, #"{"issues":[]}"#),
            (
                "search/jql", 200,
                #"{"nextPageToken":"p2","issues":[{"key":"A-1","fields":{"status":{"name":"Feito","id":"5"},"created":"2026-10-12T08:00:00.000+0000"},"changelog":{"total":0,"histories":[]}}]}"#
            ),
        ]
        let known = (categories: ["5": "done"], names: ["5": "Feito"])
        let snapshot = try await jira.fetchSprintSnapshot(
            config, sprint: sprint, sprintField: "customfield_10020", points: nil, statuses: known)
        #expect(snapshot.issues.map(\.key) == ["A-1"])
        #expect(snapshot.statusCategories == ["5": "done"])
        let paths = SprintMetricsStubProtocol.requests.compactMap { $0.url?.path }
        #expect(paths == ["/rest/api/3/search/jql", "/rest/api/3/search/jql"])
    }

    @Test func anUnreadableIssuesPageIsAnInvalidResponse() async {
        let jira = client()
        SprintMetricsStubProtocol.routes = [("search/jql", 200, "not json")]
        await #expect(throws: JiraError.invalidResponse) {
            try await jira.fetchSprintSnapshot(config, sprint: sprint, sprintField: "customfield_10020", points: nil)
        }
    }

    @Test func anUnreadableChangelogPageIsAnInvalidResponse() async {
        let jira = client()
        let one = #"{"id":"1","created":"2026-10-15T09:30:00.000+0000","items":[]}"#
        SprintMetricsStubProtocol.routes = [
            (
                "search/jql", 200,
                #"{"issues":[{"key":"A-1","fields":{"status":{"name":"X","id":"1"},"created":"2026-10-12T08:00:00.000+0000"},"changelog":{"total":5,"histories":["#
                    + one + "]}}]}"
            ),
            ("issue/A-1/changelog", 200, "{}"),
            ("rest/api/3/status", 200, statuses),
        ]
        await #expect(throws: JiraError.invalidResponse) {
            try await jira.fetchSprintSnapshot(config, sprint: sprint, sprintField: "customfield_10020", points: nil)
        }
    }
}
