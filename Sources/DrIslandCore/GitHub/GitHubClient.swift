import Foundation

public enum GitHubError: Error, Equatable {
    case notInstalled
    case notAuthenticated
    case failed(String)
    case invalidResponse
    /// The call could change something on GitHub, which this app never does (see `GitHubReadOnlyGuard`).
    case notReadOnly(String)
}

/// Talks to GitHub through the `gh` CLI: with the user's own login, or with a read-only token given in `Options.token`.
public struct GitHubClient: Sendable {
    public struct Options: Sendable, Equatable {
        public var ghPath: String?  // nil/empty = auto-detect
        public var includeReviewRequests: Bool
        public var scope: String  // "org" or "org/repo", comma-separated; empty = everything
        public var limit: Int
        public var includeMentions: Bool
        /// A fine-grained personal access token (read-only) handed to `gh` as `GH_TOKEN`, so the app does not use the
        /// broader login of `gh auth login`. nil/empty = use the user's `gh` login.
        public var token: String?

        public init(
            ghPath: String? = nil, includeReviewRequests: Bool = true, scope: String = "", limit: Int = ListLimit.standard,
            includeMentions: Bool = true,
            token: String? = nil
        ) {
            self.includeMentions = includeMentions
            self.token = token
            self.ghPath = ghPath; self.includeReviewRequests = includeReviewRequests; self.scope = scope; self.limit = limit
        }
    }

    public init() {}

    public static func locateGh(override: String? = nil) -> String? {
        let fm = FileManager.default
        var candidates = ["/opt/homebrew/bin/gh", "/usr/local/bin/gh", "/usr/bin/gh"]
        if let override, !override.isEmpty { candidates.insert(override, at: 0) }
        return candidates.first { fm.isExecutableFile(atPath: $0) }
    }

    public func fetch(_ options: Options) async throws -> PullRequestSnapshot {
        guard let gh = Self.locateGh(override: options.ghPath) else { throw GitHubError.notInstalled }
        let arguments = Self.arguments(for: options)
        let token = options.token
        let data = try await Task.detached { try Self.run(gh, arguments, token: token) }.value
        do { return try GitHubParser.parse(data) } catch { throw GitHubError.invalidResponse }
    }

    // MARK: Query building (pure, tested)

    static let fragment = """
        fragment F on PullRequest {
          number title url state createdAt updatedAt isDraft reviewDecision mergeable totalCommentsCount
          author { login ... on User { name } }
          comments(last: 30) { nodes { author { login } } }
          reviews(last: 30) { nodes { author { login } body } }
          reviewThreads(last: 30) { nodes { isResolved comments(first: 10) { nodes { author { login } } } } }
          repository { nameWithOwner }
          latestOpinionatedReviews(first: 30) { nodes { state author { login ... on User { name } } } }
          timelineItems(last: 30, itemTypes: [REVIEW_REQUESTED_EVENT]) {
            nodes { ... on ReviewRequestedEvent { requestedReviewer { ... on User { login } } } }
          }
          commits(last: 1) { nodes { commit { oid statusCheckRollup { state } } } }
        }
        """

    static func scopeQualifiers(_ scope: String) -> String {
        scope.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber || "._/-".contains($0) } }
            .map { $0.contains("/") ? "repo:\($0)" : "org:\($0)" }
            .joined(separator: " ")
    }

    static func arguments(for options: Options) -> [String] {
        let scope = scopeQualifiers(options.scope)
        let common = "is:pr is:open archived:false sort:updated-desc" + (scope.isEmpty ? "" : " " + scope)
        var query = "query($a:String!,$n:Int!"
        var body = "authored: search(query:$a,type:ISSUE,first:$n){issueCount nodes{...F}} viewer{login}"
        var args = ["api", "graphql", "-f", "a=author:@me \(common)", "-F", "n=\(ListLimit.clamped(options.limit))"]
        if options.includeReviewRequests {
            query += ",$r:String!"
            body += " review: search(query:$r,type:ISSUE,first:$n){issueCount nodes{...F}}"
            args += ["-f", "r=review-requested:@me \(common)"]
            // GitHub drops the user from the requested reviewers once they review, even with just a comment, so the PRs
            // they reviewed are fetched separately and stay in the list until they approve.
            query += ",$d:String!"
            body += " reviewed: search(query:$d,type:ISSUE,first:$n){issueCount nodes{...F}}"
            args += ["-f", "d=reviewed-by:@me -author:@me \(common)"]
        }
        // Merged PRs only tell "merged" from "closed"; mentions are tracked for alerts. Both are cheap and optional.
        query += ",$m:String!"
        body += " merged: search(query:$m,type:ISSUE,first:10){nodes{...on PullRequest{url}}}"
        args += ["-f", "m=author:@me is:pr is:merged archived:false sort:updated-desc" + (scope.isEmpty ? "" : " " + scope)]
        if options.includeMentions {
            query += ",$t:String!"
            body += " mentions: search(query:$t,type:ISSUE,first:10){nodes{...F}}"
            args += ["-f", "t=mentions:@me -author:@me \(common)"]
        }
        query += "){ \(body) }\n\(fragment)"
        return args + ["-f", "query=\(query)"]
    }

    static func classify(stderr: String, status: Int32) -> GitHubError {
        let text = stderr.lowercased()
        if text.contains("gh auth login") || text.contains("not logged in") || text.contains("http 401") || text.contains("bad credentials")
        {
            return .notAuthenticated
        }
        let firstLine = stderr.split(separator: "\n").first.map(String.init) ?? "gh terminou com código \(status)"
        return .failed(String(firstLine.prefix(200)))
    }

    /// The environment `gh` runs in: a fixed `PATH`, no prompts or update notices and, when given, the token as `GH_TOKEN`
    /// (which `gh` prefers over its stored login). Without a token, an inherited `GH_TOKEN` is dropped so the behaviour
    /// does not depend on how the app was launched.
    static func environment(token: String?, base: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        var env = base
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        env["GH_PROMPT_DISABLED"] = "1"
        env["GH_NO_UPDATE_NOTIFIER"] = "1"
        env["NO_COLOR"] = "1"
        env.removeValue(forKey: "GH_TOKEN")
        env.removeValue(forKey: "GITHUB_TOKEN")
        if let token = token?.trimmingCharacters(in: .whitespacesAndNewlines), !token.isEmpty { env["GH_TOKEN"] = token }
        return env
    }

    // MARK: Process

    /// Runs `gh` and returns its stdout; `input` is written to its stdin (for `gh api --input -`).
    static func run(
        _ executable: String, _ arguments: [String], input: Data? = nil, token: String? = nil, allowGistWrite: Bool = false
    ) throws -> Data {
        try GitHubReadOnlyGuard.validate(arguments, allowGistWrite: allowGistWrite)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = environment(token: token)
        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        let inPipe = input.map { _ in Pipe() }
        // Never inherit the app's stdin: without a body `gh` must not wait for one.
        process.standardInput = inPipe ?? FileHandle.nullDevice
        do { try process.run() } catch { throw GitHubError.notInstalled }
        // The body is written and stderr drained on threads of their own, not on a dispatch queue: this function
        // blocks its caller (often a thread of the Swift concurrency pool), and with a few calls at once the queue's
        // threads can all be taken by blocked callers, so the helper never runs and `gh` waits forever for its stdin.
        if let inPipe, let input {
            // Off this thread so a large body cannot block while gh waits to drain its own stdout.
            Thread.detachNewThread {
                inPipe.fileHandleForWriting.write(input)
                try? inPipe.fileHandleForWriting.close()
            }
        }
        // Drained concurrently so a chatty gh cannot fill the pipe and deadlock.
        let errBox = DataBox()
        let group = DispatchGroup()
        group.enter()
        Thread.detachNewThread {
            errBox.data = err.fileHandleForReading.readDataToEndOfFile()
            group.leave()
        }
        let outData = out.fileHandleForReading.readDataToEndOfFile()
        group.wait()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw classify(stderr: String(data: errBox.data, encoding: .utf8) ?? "", status: process.terminationStatus)
        }
        return outData
    }
}

private final class DataBox: @unchecked Sendable { var data = Data() }
