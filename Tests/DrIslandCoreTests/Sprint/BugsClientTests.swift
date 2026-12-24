import Foundation
import Testing

@testable import DrIslandCore

/// Answers the bugs reads by URL substring and records them. Its own class (not `JiraStubProtocol`) so this suite can
/// run alongside the other Jira suites without sharing their static state.
final class BugsStubProtocol: URLProtocol, @unchecked Sendable {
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

/// `fetchBugs` run against a stubbed session.
@Suite(.serialized) struct BugsClientFetchTests {
    private let config = JiraConfig(site: "acme.atlassian.net", email: "ana@acme.com", token: "secret")
    private let types = #"[{"id":"1","name":"Bug"},{"id":"2","name":"Task"},{"id":"3","name":"Sub-bug","subtask":true}]"#

    private func client() -> JiraClient {
        BugsStubProtocol.reset()
        let session = URLSessionConfiguration.ephemeral
        session.protocolClasses = [BugsStubProtocol.self]
        return JiraClient(session: URLSession(configuration: session))
    }

    private func bug(_ key: String, done: Bool = false) -> String {
        let status = done ? "done" : "new"
        return
            #"{"key":"\#(key)","fields":{"created":"2026-10-12T08:00:00.000+0000","resolutiondate":\#(done ? "\"2026-10-14T08:00:00.000+0000\"" : "null"),"status":{"statusCategory":{"key":"\#(status)"}}}}"#
    }

    private func page(_ keys: [String], total: Int) -> String {
        #"{"total":\#(total),"issues":[\#(keys.map { bug($0, done: $0.hasSuffix("1")) }.joined(separator: ","))]}"#
    }

    @Test func readsRecentBugsAndTheOpenCountWithGETsOnly() async throws {
        let jira = client()
        BugsStubProtocol.routes = [
            ("rest/api/3/issuetype", 200, types),
            ("maxResults=0", 200, #"{"total":7,"issues":[]}"#),
            ("rest/agile/1.0/board/9/issue", 200, page(["B-1", "B-2"], total: 2)),
        ]
        let result = try await jira.fetchBugs(config, boardID: 9, weeks: 4)
        #expect(result.recent.map(\.key) == ["B-1", "B-2"])
        #expect(result.recent[0].resolved != nil && result.recent[1].resolved == nil)
        #expect(result.openCount == 7)
        let requests = BugsStubProtocol.requests
        #expect(requests.count == 3)
        #expect(requests.allSatisfy { ($0.httpMethod ?? "GET") == "GET" && $0.httpBody == nil })
        let queries = requests.compactMap { $0.url?.absoluteString.removingPercentEncoding }
        #expect(queries[1].contains("issuetype in (1)") && queries[1].contains("-5w"))
        #expect(queries[2].contains("statusCategory != Done"))
    }

    @Test func pagesUntilTheTotalIsReached() async throws {
        let jira = client()
        let full = page((1...100).map { "B-\($0)" }, total: 150)
        BugsStubProtocol.routes = [
            ("rest/api/3/issuetype", 200, types),
            ("maxResults=0", 200, #"{"total":0}"#),
            ("startAt=0", 200, full),
            ("startAt=100", 200, page(["C-1"], total: 150)),
        ]
        let result = try await jira.fetchBugs(config, boardID: 9)
        #expect(result.recent.count == 101)
        #expect(BugsStubProtocol.requests.count == 4)
    }

    @Test func aSiteWithoutBugTypesNeedsNoSearch() async throws {
        let jira = client()
        BugsStubProtocol.routes = [("rest/api/3/issuetype", 200, #"[{"id":"2","name":"Task"}]"#)]
        let result = try await jira.fetchBugs(config, boardID: 9)
        #expect(result.recent.isEmpty && result.openCount == 0)
        #expect(BugsStubProtocol.requests.count == 1)
    }

    @Test func unreadableRepliesAreInvalidResponses() async {
        let jira = client()
        BugsStubProtocol.routes = [("rest/api/3/issuetype", 200, #"{"not":"a list"}"#)]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchBugs(config, boardID: 9) }

        BugsStubProtocol.routes = [
            ("rest/api/3/issuetype", 200, types),
            ("maxResults=0", 200, #"{"issues":[]}"#),
            ("rest/agile/1.0/board", 200, #"{"total":0,"issues":[]}"#),
        ]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchBugs(config, boardID: 9) }

        BugsStubProtocol.routes = [
            ("rest/api/3/issuetype", 200, types),
            ("rest/agile/1.0/board", 200, #"{"total":0}"#),
        ]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchBugs(config, boardID: 9) }
    }

    @Test func issueTypesURLIsTheRestEndpoint() throws {
        let site = try #require(URL(string: "https://acme.atlassian.net"))
        #expect(BugsRequests.issueTypesURL(site: site).absoluteString == "https://acme.atlassian.net/rest/api/3/issuetype")
    }

    @Test func weeksAndStuckTasksAreIdentifiedByTheirKey() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(BugWeek(start: start, created: 1, resolved: 0).id == start)
        #expect(FlowStuckTask(key: "TEP-1", statusName: "Em curso", days: 3, isFlagged: false).id == "TEP-1")
    }
}

@Suite struct BugsClientTests {
    @Test func bugTypesAreFoundByTheSameRuleAsTheTaskRows() {
        let json =
            #"[{"id":"1","name":"Problema","subtask":false},{"id":"2","name":"História","subtask":false},{"id":"3","name":"Bug","subtask":true},{"id":"4","name":"Erro","subtask":false}]"#
        #expect(BugsParser.bugTypeIDs(Data(json.utf8)) == ["1", "4"])
    }

    @Test func parsesCreatedAndResolutionDatesAndSkipsBrokenOnes() throws {
        let json =
            #"{"issues":[{"key":"B-1","fields":{"created":"2026-10-20T09:00:00.000+0000","resolutiondate":"2026-10-22T09:00:00.000+0000"}},{"key":"B-2","fields":{"created":"2026-10-21T09:00:00.000+0000","resolutiondate":null}},{"key":"B-3","fields":{}}]}"#
        let records = try #require(BugsParser.records(Data(json.utf8)))
        #expect(records.map(\.key) == ["B-1", "B-2"])
        #expect(records[0].resolved != nil && records[1].resolved == nil)
    }

    @Test func queriesKeepOnlyTheBugTypesAndLeaveTheScopeToTheBoard() {
        #expect(
            BugsRequests.recentJQL(typeIDs: ["1", "4"], weeks: 8)
                == "issuetype in (1,4) AND (created >= -9w OR resolved >= -9w OR (statusCategory = Done AND statusCategoryChangedDate >= -9w))"
        )
        #expect(BugsRequests.openJQL(typeIDs: ["1"]) == "issuetype in (1) AND statusCategory != Done")
    }

    @Test func boardIssuesURLIsScopedToTheBoardAndAsksOnlyForTheDates() throws {
        let url = try #require(
            BugsRequests.boardIssuesURL(
                site: URL(string: "https://x.atlassian.net")!, boardID: 483, jql: "issuetype in (1)", startAt: 100, maxResults: 100))
        let text = url.absoluteString
        #expect(text.hasPrefix("https://x.atlassian.net/rest/agile/1.0/board/483/issue?"))
        #expect(
            text.contains("fields=created,resolutiondate,status,statuscategorychangedate") && text.contains("startAt=100")
                && text.contains("maxResults=100"))
    }

    /// DF's workflow closes bugs («Released», «Correção Online») without setting a resolution.
    @Test func aBugInADoneStatusIsResolvedEvenWithoutAResolution() throws {
        let done = #"{"statusCategory":{"key":"done"}}"#, open = #"{"statusCategory":{"key":"indeterminate"}}"#
        let json =
            #"{"issues":["#
            + #"{"key":"B-1","fields":{"created":"2026-10-20T09:00:00.000+0000","resolutiondate":null,"statuscategorychangedate":"2026-10-25T09:00:00.000+0000","status":"#
            + done + "}},"
            + #"{"key":"B-2","fields":{"created":"2026-10-20T09:00:00.000+0000","resolutiondate":"2026-10-22T09:00:00.000+0000","statuscategorychangedate":"2026-10-24T09:00:00.000+0000","status":"#
            + done + "}},"
            + #"{"key":"B-3","fields":{"created":"2026-10-20T09:00:00.000+0000","resolutiondate":"2026-10-22T09:00:00.000+0000","statuscategorychangedate":"2026-10-23T09:00:00.000+0000","status":"#
            + open + "}}"
            + "]}"
        let records = try #require(BugsParser.records(Data(json.utf8)))
        #expect(records[0].resolved == SprintParser.parseDate("2026-10-25T09:00:00.000+0000"))
        #expect(records[1].resolved == SprintParser.parseDate("2026-10-22T09:00:00.000+0000"))
        #expect(records[2].resolved == nil)  // reopened: a stale resolution date does not count
    }

    @Test func readsTheExactTotalOfABoardSearch() {
        #expect(BugsParser.total(Data(#"{"startAt":0,"maxResults":0,"total":137,"issues":[]}"#.utf8)) == 137)
        #expect(BugsParser.total(Data(#"{"issues":[]}"#.utf8)) == nil)
    }
}
