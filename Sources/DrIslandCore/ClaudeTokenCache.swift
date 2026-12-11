import Foundation

/// The Claude Code OAuth access token and when it expires (nil when the keychain item does not say).
public struct ClaudeToken: Sendable, Equatable {
    public let value: String
    public let expiresAt: Date?

    public init(value: String, expiresAt: Date?) {
        self.value = value
        self.expiresAt = expiresAt
    }
}

/// Keeps the token in memory so each usage reading does not start `/usr/bin/security`. It is read again when there is
/// none, when it expires within `margin`, or after `invalidate()` (the API refused it). Never written anywhere.
public actor ClaudeTokenCache {
    public typealias Loader = @Sendable () async throws -> ClaudeToken

    private let load: Loader
    private let margin: TimeInterval
    private var cached: ClaudeToken?

    public init(margin: TimeInterval = 60, load: @escaping Loader) {
        self.load = load
        self.margin = margin
    }

    /// The token, and whether it was just read from the keychain (a cached one may be stale).
    public func token(now: Date = Date()) async throws -> (value: String, fresh: Bool) {
        if let cached, cached.expiresAt.map({ $0.timeIntervalSince(now) > margin }) ?? true {
            return (cached.value, false)
        }
        let token = try await load()
        cached = token
        return (token.value, true)
    }

    public func invalidate() { cached = nil }
}
