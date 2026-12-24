import Foundation
import Testing

@testable import DrIslandCore

/// Answers Jira requests by URL path and records them, so the client's queries can be checked without a network.
final class JiraStubProtocol: URLProtocol, @unchecked Sendable {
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

@Suite(.serialized) struct JiraClientRequestsTests {
    private let config = JiraConfig(site: "acme.atlassian.net", email: "ana@acme.com", token: "secret")

    private func client() -> JiraClient {
        JiraStubProtocol.reset()
        let session = URLSessionConfiguration.ephemeral
        session.protocolClasses = [JiraStubProtocol.self]
        return JiraClient(session: URLSession(configuration: session))
    }

    private func issue(_ key: String) -> String {
        #"{"key":"\#(key)","fields":{"summary":"Task \#(key)","status":{"name":"To Do","statusCategory":{"key":"new"}}}}"#
    }

    @Test func everyRequestIsAReadWithBasicAuth() async throws {
        let jira = client()
        JiraStubProtocol.routes = [
            ("rest/api/3/myself", 200, #"{"displayName":"Ana Silva"}"#),
            ("rest/api/3/field", 200, "[]"),
            ("rest/agile/1.0/board", 200, #"{"values":[],"isLast":true}"#),
            ("search/jql", 200, #"{"issues":[]}"#),
        ]
        _ = try await jira.myself(config)
        _ = try await jira.sprintFieldID(config)
        _ = try await jira.fetchBoards(config)
        _ = try await jira.fetchTasks(config)
        _ = try await jira.fetchApprovals(config)
        _ = try await jira.fetchBacklog(config, jql: "project = ACME", sprintField: nil)
        let requests = JiraStubProtocol.requests
        #expect(requests.count == 6)
        #expect(requests.allSatisfy { ($0.httpMethod ?? "GET") == "GET" && $0.httpBody == nil })
        #expect(requests.allSatisfy { $0.value(forHTTPHeaderField: "Authorization")?.hasPrefix("Basic ") == true })
    }

    @Test func theLimitCutsTheUsersListsOnly() async throws {
        let jira = client()
        JiraStubProtocol.routes = [("search/jql", 200, #"{"issues":[]}"#)]
        var small = config
        small.maxResults = 2
        _ = try await jira.fetchTasks(small)
        _ = try await jira.fetchApprovals(small)
        _ = try await jira.fetchSprintTasks(small, field: nil, sprintIDs: [1])
        _ = try await jira.fetchKeys(small, jql: ApprovalRule.secondReviewJQL)
        let asked = JiraStubProtocol.requests.compactMap { request in
            URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "maxResults" }?.value
        }
        #expect(asked == ["2", "2", "50", "50"])
    }

    @Test func incompleteConfigNeverReachesTheNetwork() async {
        let jira = client()
        await #expect(throws: JiraError.notConfigured) {
            try await jira.myself(JiraConfig(site: "", email: "", token: ""))
        }
        #expect(JiraStubProtocol.requests.isEmpty)
    }

    @Test func httpStatusesBecomeErrors() async {
        let jira = client()
        for (status, expected) in [(401, JiraError.unauthorized), (403, .unauthorized), (429, .rateLimited), (500, .http(500))] {
            JiraStubProtocol.routes = [("rest/api/3/myself", status, "{}")]
            await #expect(throws: expected) { try await jira.myself(config) }
        }
    }

    @Test func boardsAreSortedByNameAndPaged() async throws {
        let jira = client()
        JiraStubProtocol.routes = [
            ("startAt=0", 200, #"{"isLast":false,"values":[{"id":2,"name":"zeta"},{"id":1,"name":"Alpha"}]}"#),
            ("startAt=2", 200, #"{"isLast":true,"values":[{"id":3,"name":"beta"}]}"#),
        ]
        let boards = try await jira.fetchBoards(config)
        #expect(boards.map(\.name) == ["Alpha", "beta", "zeta"])
        #expect(JiraStubProtocol.requests.count == 2)
    }

    @Test func invalidBoardPayloadThrows() async {
        let jira = client()
        JiraStubProtocol.routes = [("rest/agile/1.0/board", 200, "not json")]
        await #expect(throws: JiraError.invalidResponse) { try await jira.fetchBoards(config) }
    }

    @Test func backlogFollowsPagesUntilTheLimit() async throws {
        let jira = client()
        JiraStubProtocol.routes = [
            ("nextPageToken=p2", 200, #"{"issues":[\#(issue("A-3"))],"isLast":true}"#),
            ("search/jql", 200, #"{"issues":[\#(issue("A-1")),\#(issue("A-2"))],"nextPageToken":"p2","isLast":false}"#),
        ]
        let result = try await jira.fetchBacklog(config, jql: "project = A", sprintField: nil, limit: 100)
        #expect(result.groups.flatMap(\.tasks).map(\.key) == ["A-1", "A-2", "A-3"])
        #expect(!result.truncated)
    }

    @Test func backlogIsTruncatedAtTheLimit() async throws {
        let jira = client()
        JiraStubProtocol.routes = [
            ("search/jql", 200, #"{"issues":[\#(issue("A-1")),\#(issue("A-2"))],"nextPageToken":"more","isLast":false}"#)
        ]
        let result = try await jira.fetchBacklog(config, jql: "project = A", sprintField: nil, limit: 2)
        #expect(result.groups.flatMap(\.tasks).count == 2)
        #expect(result.truncated)
    }

    @Test func sprintMembershipSkipsInvalidKeysAndRetriesOneByOneOnA400() async throws {
        let jira = client()
        let active = #"{"issues":[{"key":"ACME-1","fields":{"customfield_1":[{"state":"active"}]}}]}"#
        JiraStubProtocol.routes = [
            ("key in (ACME-1,ACME-9)", 400, "{}"),
            ("key in (ACME-1)", 200, active),
            ("key in (ACME-9)", 400, "{}"),
        ]
        let result = try await jira.fetchSprintMembership(config, keys: ["ACME-1", "ACME-9", "not a key"], field: "customfield_1")
        #expect(result == ["ACME-1": true, "ACME-9": false])
        #expect(try await jira.fetchSprintMembership(config, keys: ["nope"], field: "customfield_1").isEmpty)
    }

    @Test func activeSprintsPrefersTheUsersOwnTasksThenAnyOpenSprint() async throws {
        let jira = client()
        let sprint =
            #"{"issues":[{"fields":{"customfield_1":[{"id":7,"name":"Sprint 7","state":"active","boardId":3,"startDate":"2026-12-01T09:00:00.000Z","endDate":"2026-12-15T09:00:00.000Z"}]}}]}"#
        JiraStubProtocol.routes = [
            ("assignee was currentUser()", 200, #"{"issues":[]}"#),
            ("openSprints()", 200, sprint),
        ]
        let result = try await jira.fetchActiveSprints(config, field: "customfield_1")
        #expect(result.sprints.map(\.name) == ["Sprint 7"])
        #expect(result.field == "customfield_1")
        #expect(JiraStubProtocol.requests.count == 2)
    }

    @Test func noSprintFieldMeansNoSprints() async throws {
        let jira = client()
        JiraStubProtocol.routes = [("rest/api/3/field", 200, "[]")]
        let result = try await jira.fetchActiveSprints(config, field: nil)
        #expect(result.sprints.isEmpty && result.field == nil)
    }

    @Test func sprintTasksQueryNamesTheSprintsAndSkipsWhenEmpty() async throws {
        #expect(JiraClient.sprintTasksJQL(field: "customfield_1", sprintIDs: [4, 9]).contains("in (4,9)"))
        let jira = client()
        #expect(try await jira.fetchSprintTasks(config, field: "customfield_1", sprintIDs: []).isEmpty)
        #expect(JiraStubProtocol.requests.isEmpty)
    }

    @Test func fetchKeysReturnsTheKeysOfTheSearch() async throws {
        let jira = client()
        JiraStubProtocol.routes = [("search/jql", 200, #"{"issues":[\#(issue("A-1")),\#(issue("A-2"))]}"#)]
        #expect(try await jira.fetchKeys(config, jql: "labels = 2nd_review") == ["A-1", "A-2"])
    }
}
