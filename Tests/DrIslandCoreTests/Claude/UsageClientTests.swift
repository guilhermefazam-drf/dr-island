import Foundation
import Testing

@testable import DrIslandCore

/// Answers every request with a fixed status and body, so the client is exercised without touching the real API.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var status = 200
    nonisolated(unsafe) static var headers: [String: String] = [:]
    nonisolated(unsafe) static var body = Data()
    /// Overrides `status` for requests sent with these bearer tokens.
    nonisolated(unsafe) static var statusByToken: [String: Int] = [:]

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        let token = request.value(forHTTPHeaderField: "Authorization")?.replacingOccurrences(of: "Bearer ", with: "") ?? ""
        let response = HTTPURLResponse(
            url: request.url!, statusCode: Self.statusByToken[token] ?? Self.status, httpVersion: nil, headerFields: Self.headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.body)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@Suite(.serialized) struct UsageClientTests {
    private func client() -> UsageClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return UsageClient(tokenProvider: { "fake-token" }, session: URLSession(configuration: config))
    }

    @Test func fixedSuccessResponse() async throws {
        StubURLProtocol.status = 200
        StubURLProtocol.body = Data(
            #"{"five_hour":{"utilization":46.0,"resets_at":"2026-10-17T14:50:00+00:00"},"seven_day":{"utilization":57.0,"resets_at":null}}"#
                .utf8)
        let usage = try await client().fetch()
        #expect(usage.session?.utilization == 46.0)
        #expect(usage.weekly?.utilization == 57.0)
    }

    @Test func refusedCachedTokenIsReadAgainOnceThenDropped() async throws {
        final class Count: @unchecked Sendable {
            let lock = NSLock(); var n = 0;
            func bump() -> Int {
                lock.withLock {
                    n += 1; return n
                }
            }
        }
        let reads = Count()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let client = UsageClient(tokenProvider: { "tok-\(reads.bump())" }, session: URLSession(configuration: config))
        StubURLProtocol.headers = [:]
        StubURLProtocol.status = 200
        StubURLProtocol.body = Data(#"{"five_hour":{"utilization":10.0,"resets_at":null},"seven_day":null}"#.utf8)
        _ = try await client.fetch()
        _ = try await client.fetch()
        #expect(reads.n == 1)
        StubURLProtocol.status = 401
        await #expect(throws: UsageError.unauthorized) { try await client.fetch() }
        #expect(reads.n == 2)  // the cached token was refused, so it was read again and retried once
        StubURLProtocol.status = 200
        _ = try await client.fetch()
        #expect(reads.n == 3)  // the refused token was not kept
    }

    @Test func fixedRateLimit() async {
        StubURLProtocol.status = 429
        StubURLProtocol.headers = ["Retry-After": "30"]
        StubURLProtocol.body = Data()
        await #expect(throws: UsageError.rateLimited(retryAfter: 30)) { try await client().fetch() }
        StubURLProtocol.headers = [:]
    }

    /// The endpoint limits each access token: once Claude Code has refreshed its token (as it does when a session
    /// starts), a 429 on the cached one is retried at once with the new token from the keychain.
    @Test func rateLimitedCachedTokenIsSwappedForARefreshedOne() async throws {
        final class Keychain: @unchecked Sendable {
            let lock = NSLock(); var value = "old"; var reads = 0
            func read() -> String {
                lock.withLock {
                    reads += 1; return value
                }
            }
        }
        let keychain = Keychain()
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        let client = UsageClient(tokenProvider: { keychain.read() }, session: URLSession(configuration: config))
        defer { StubURLProtocol.statusByToken = [:] }
        StubURLProtocol.headers = [:]
        StubURLProtocol.status = 200
        StubURLProtocol.body = Data(#"{"five_hour":{"utilization":12.0,"resets_at":null},"seven_day":null}"#.utf8)
        _ = try await client.fetch()
        StubURLProtocol.statusByToken = ["old": 429]
        // Not refreshed yet: the 429 stands.
        await #expect(throws: UsageError.rateLimited(retryAfter: nil)) { try await client.fetch() }
        #expect(await client.tokenChanged() == false)
        keychain.lock.withLock { keychain.value = "new" }
        #expect(await client.tokenChanged() == true)
        #expect(try await client.fetch().session?.utilization == 12.0)
        // A refresh found during a fetch is used straight away.
        StubURLProtocol.statusByToken = ["new": 429]
        keychain.lock.withLock { keychain.value = "newer" }
        #expect(try await client.fetch().session?.utilization == 12.0)
    }
}

@Suite struct RetryDelayTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func secondsHeader() {
        #expect(UsageClient.retryDelay(from: ["retry-after": "90"], now: now) == 90)
    }
    @Test func zeroMeansUnknown() {
        #expect(UsageClient.retryDelay(from: ["retry-after": "0"], now: now) == nil)
        #expect(UsageClient.retryDelay(from: [:], now: now) == nil)
    }
    @Test func resetHeaderAsEpochAndLongestWins() {
        let headers = ["retry-after": "10", "anthropic-ratelimit-unified-reset": String(Int(now.timeIntervalSince1970) + 600)]
        #expect(UsageClient.retryDelay(from: headers, now: now) == 600)
    }
}
