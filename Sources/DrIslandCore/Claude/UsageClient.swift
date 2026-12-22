import Foundation

public enum UsageError: Error, Equatable {
    case noCredentials
    case unauthorized
    case rateLimited(retryAfter: TimeInterval?)
    case http(Int)
    case network
    case invalidResponse
}

public struct UsageClient: Sendable {
    /// `DR_ISLAND_USAGE_TRACE=1`: every usage response body is printed to stderr (development aid, to see fields the
    /// parser does not read yet; the token is never printed).
    static let traces = ProcessInfo.processInfo.environment["DR_ISLAND_USAGE_TRACE"] != nil
    public typealias TokenProvider = @Sendable () async throws -> String

    public static let defaultEndpoint = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    private let tokens: ClaudeTokenCache
    private let session: URLSession
    private let endpoint: URL

    /// Reads the token from the keychain once and keeps it in memory until it expires or the API refuses it.
    public init(
        tokens: ClaudeTokenCache = ClaudeTokenCache { try await ClaudeCredentials.loadToken() },
        session: URLSession = .shared,
        endpoint: URL = UsageClient.defaultEndpoint
    ) {
        self.tokens = tokens
        self.session = session
        self.endpoint = endpoint
    }

    /// A fixed token source (tests): asked again whenever the cached token is dropped.
    public init(tokenProvider: @escaping TokenProvider, session: URLSession = .shared, endpoint: URL = UsageClient.defaultEndpoint) {
        self.init(
            tokens: ClaudeTokenCache { ClaudeToken(value: try await tokenProvider(), expiresAt: nil) }, session: session, endpoint: endpoint
        )
    }

    /// A refused token that came from the cache may just be stale (Claude Code refreshed it in the keychain):
    /// it is read again once and the request retried. A refused token is never kept.
    public func fetch() async throws -> Usage {
        let (token, fresh) = try await tokens.token()
        do {
            return try await fetch(token: token)
        } catch UsageError.unauthorized {
            await tokens.invalidate()
            guard !fresh else { throw UsageError.unauthorized }
            let (reread, _) = try await tokens.token()
            do { return try await fetch(token: reread) } catch UsageError.unauthorized {
                await tokens.invalidate()
                throw UsageError.unauthorized
            }
        } catch UsageError.rateLimited(let retryAfter) {
            // The endpoint limits each access token. Claude Code refreshes its token (for instance when a session
            // starts) and the new one is not limited, so a cached token that got a 429 is checked against the keychain.
            guard !fresh, (try? await tokens.reload()) == true else { throw UsageError.rateLimited(retryAfter: retryAfter) }
            let (reread, _) = try await tokens.token()
            return try await fetch(token: reread)
        }
    }

    /// Reads the keychain again; true when Claude Code has refreshed the token since the last reading, so a rate
    /// limit that applied to the old token no longer holds.
    public func tokenChanged() async -> Bool {
        (try? await tokens.reload()) ?? false
    }

    private func fetch(token: String) async throws -> Usage {
        var request = URLRequest(url: endpoint, timeoutInterval: 15)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.setValue("dr-island/0.1", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do { (data, response) = try await session.data(for: request) } catch { throw UsageError.network }
        if Self.traces, let body = String(data: data, encoding: .utf8) {
            FileHandle.standardError.write(Data("[usage] \(body)\n".utf8))
        }
        guard let http = response as? HTTPURLResponse else { throw UsageError.invalidResponse }

        switch http.statusCode {
        case 200..<300:
            do { return try UsageParser.parse(data) } catch { throw UsageError.invalidResponse }
        case 401, 403:
            throw UsageError.unauthorized
        case 429:
            throw UsageError.rateLimited(
                retryAfter: Self.retryDelay(
                    from: http.allHeaderFields.reduce(into: [String: String]()) {
                        if let k = $1.key as? String, let v = $1.value as? String { $0[k.lowercased()] = v }
                    }))
        default:
            throw UsageError.http(http.statusCode)
        }
    }

    /// How long the server says to wait, from `Retry-After` (seconds or an HTTP date) or the rate-limit reset headers
    /// (epoch seconds or ISO 8601). `nil` when none gives a positive wait. Header names are lowercased.
    static func retryDelay(from headers: [String: String], now: Date = Date()) -> TimeInterval? {
        var candidates: [TimeInterval] = []
        if let value = headers["retry-after"] {
            if let seconds = TimeInterval(value) {
                candidates.append(seconds)
            } else if let date = Self.httpDate.date(from: value) {
                candidates.append(date.timeIntervalSince(now))
            }
        }
        for (name, value) in headers where name.hasPrefix("anthropic-ratelimit") && name.hasSuffix("reset") {
            if let epoch = TimeInterval(value) {
                candidates.append((epoch > 1e12 ? epoch / 1000 : epoch) - now.timeIntervalSince1970)
            } else if let date = UsageParser.parseDate(value) {
                candidates.append(date.timeIntervalSince(now))
            }
        }
        return candidates.filter { $0 > 0 && $0 < 24 * 3600 }.max()
    }

    private static let httpDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "GMT")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return f
    }()
}
