import Foundation
import Testing

/// Jira and GitHub are read-only for this app, and that holds only while every request goes through the two guarded
/// paths (`JiraClient.get` and `GitHubClient.run`). These tests read the sources and fail when a new network call,
/// process launch or gist-write opening appears anywhere else, so a second, unguarded path cannot slip in unnoticed.
/// When one of them fails on purpose, route the new call through the guard, or add the file here with a reason.
@Suite struct ReadOnlyBoundaryTests {
    private static let sources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sources")

    /// Files (relative to `Sources/`) whose code matches `pattern`, comments left out.
    private func files(matching pattern: String) throws -> Set<String> {
        let regex = try NSRegularExpression(pattern: pattern)
        let root = Self.sources.standardizedFileURL.path + "/"
        var found: Set<String> = []
        let enumerator = FileManager.default.enumerator(at: Self.sources, includingPropertiesForKeys: nil)
        while let url = enumerator?.nextObject() as? URL {
            guard url.pathExtension == "swift" else { continue }
            let code = try String(contentsOf: url, encoding: .utf8)
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? String(line) }
                .joined(separator: "\n")
            if regex.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)) != nil {
                found.insert(String(url.standardizedFileURL.path.dropFirst(root.count)))
            }
        }
        return found
    }

    @Test func theSourcesAreFound() throws {
        #expect(try files(matching: "struct JiraClient").contains("DrIslandCore/Jira/Jira.swift"))
    }

    @Test func networkRequestsLiveOnlyInKnownFiles() throws {
        let allowed: Set<String> = [
            "DrIslandCore/Jira/Jira.swift",  // JiraClient.get, behind requireReadOnly
            "DrIslandCore/Claude/UsageClient.swift",  // GET of the Claude usage, not Jira or GitHub
            "DrIsland/Features/Music/MusicStore.swift",  // GET of the album artwork
        ]
        let pattern = #"\.(data|bytes|upload|download)\((for|from):|dataTask\(|uploadTask\(|downloadTask\(|webSocketTask\("#
        #expect(try files(matching: pattern).subtracting(allowed).isEmpty)
    }

    @Test func processesAreLaunchedOnlyInKnownFiles() throws {
        let allowed: Set<String> = [
            "DrIslandCore/GitHub/GitHubClient.swift",  // GitHubClient.run, behind GitHubReadOnlyGuard
            "DrIslandCore/Storage/Keychain.swift",  // /usr/bin/security
            "DrIsland/Features/Music/MusicStore.swift",  // /usr/bin/perl for Now Playing
            "DrIsland/System/ErrorLog.swift",  // /usr/bin/sample and the relaunch
        ]
        #expect(try files(matching: #"\bProcess\(|launchedProcess|\bNSTask\b|posix_spawn|(?<![.\w])system\("#).subtracting(allowed).isEmpty)
    }

    @Test func onlyTheJiraClientTouchesItsSession() throws {
        #expect(
            try files(matching: #"session\.data\("#).subtracting(["DrIslandCore/Jira/Jira.swift", "DrIslandCore/Claude/UsageClient.swift"])
                .isEmpty)
    }

    @Test func onlyTheGistSyncMayWriteToGitHub() throws {
        #expect(try files(matching: #"allowGistWrite:\s*true"#) == ["DrIslandCore/Sync/HistorySync.swift"])
        #expect(try files(matching: #"GitHubClient\.run\("#).subtracting(["DrIslandCore/Sync/HistorySync.swift"]).isEmpty)
    }
}
