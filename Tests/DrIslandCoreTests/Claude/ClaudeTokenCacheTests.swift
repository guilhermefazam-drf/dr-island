import Foundation
import Testing

@testable import DrIslandCore

/// Counts keychain reads and hands out numbered tokens.
private final class Loads: @unchecked Sendable {
    private let lock = NSLock()
    private var count = 0
    var expiresIn: TimeInterval?
    var total: Int { lock.withLock { count } }
    func next(now: Date) -> ClaudeToken {
        lock.withLock {
            count += 1
            return ClaudeToken(value: "tok-\(count)", expiresAt: expiresIn.map { now.addingTimeInterval($0) })
        }
    }
}

@Suite struct ClaudeTokenCacheTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    @Test func readsTheKeychainOnce() async throws {
        let loads = Loads()
        let start = start
        let cache = ClaudeTokenCache { loads.next(now: start) }
        let first = try await cache.token(now: start)
        let second = try await cache.token(now: start.addingTimeInterval(3600))
        #expect(first == ("tok-1", true))
        #expect(second == ("tok-1", false))
        #expect(loads.total == 1)
    }

    @Test func readsAgainShortlyBeforeItExpires() async throws {
        let loads = Loads()
        loads.expiresIn = 600
        let start = start
        let cache = ClaudeTokenCache(margin: 60) { loads.next(now: start) }
        _ = try await cache.token(now: start)
        #expect(try await cache.token(now: start.addingTimeInterval(500)).value == "tok-1")
        #expect(try await cache.token(now: start.addingTimeInterval(560)).value == "tok-2")
    }

    @Test func invalidateDropsIt() async throws {
        let loads = Loads()
        let start = start
        let cache = ClaudeTokenCache { loads.next(now: start) }
        _ = try await cache.token(now: start)
        await cache.invalidate()
        #expect(try await cache.token(now: start) == ("tok-2", true))
    }

    @Test func parsesTheExpiryInMilliseconds() throws {
        let json = #"{"claudeAiOauth":{"accessToken":"tok","expiresAt":1765000000000}}"#
        let token = try ClaudeCredentials.parseToken(from: Data(json.utf8))
        #expect(token.expiresAt == Date(timeIntervalSince1970: 1_765_000_000))
    }
}
