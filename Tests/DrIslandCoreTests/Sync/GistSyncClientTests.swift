import Foundation
import Testing

@testable import DrIslandCore

/// Runs `GistSyncClient` against a fake `gh` shell script that logs its arguments and answers from the test, so the sync
/// flow is exercised without GitHub.
@Suite struct GistSyncClientTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func entry(_ minutesAgo: Double) -> AlertEntry {
        AlertEntry(date: now.addingTimeInterval(-minutesAgo * 60), kind: .approved, prID: "pr\(minutesAgo)", ref: "#1", message: "GIT - x")
    }

    private func gistJSON(_ backup: HistoryBackup) -> String {
        let files = GistSyncClient.body(backup, create: false)
        return String(decoding: files, as: UTF8.self)
    }

    /// A fake `gh`. `cases` maps a substring of the arguments to the stdout it prints (or `FAIL:<stderr>` to exit 1).
    private struct FakeGH {
        let directory: URL
        var path: String { directory.appendingPathComponent("gh").path }
        var log: [String] {
            ((try? String(contentsOf: directory.appendingPathComponent("log"), encoding: .utf8)) ?? "")
                .split(separator: "\n").map(String.init)
        }

        init(_ cases: [(String, String)]) throws {
            directory = FileManager.default.temporaryDirectory.appendingPathComponent("fake-gh-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var script = "#!/bin/bash\necho \"$*\" >> \"$(dirname \"$0\")/log\"\nargs=\"$*\"\n"
            for (index, (match, reply)) in cases.enumerated() {
                let file = directory.appendingPathComponent("reply\(index)")
                if reply.hasPrefix("FAIL:") {
                    try String(reply.dropFirst(5)).write(to: file, atomically: true, encoding: .utf8)
                    script += "if [[ \"$args\" == *'\(match)'* ]]; then cat \"$(dirname \"$0\")/reply\(index)\" >&2; exit 1; fi\n"
                } else {
                    try reply.write(to: file, atomically: true, encoding: .utf8)
                    script +=
                        "if [[ \"$args\" == *'\(match)'* ]]; then cat > /dev/null; cat \"$(dirname \"$0\")/reply\(index)\"; exit 0; fi\n"
                }
            }
            script += "echo \"unexpected: $args\" >&2; exit 2\n"
            try script.write(to: directory.appendingPathComponent("gh"), atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path)
        }

        func remove() { try? FileManager.default.removeItem(at: directory) }
    }

    @Test func loginIsTrimmedAndMustNotBeEmpty() throws {
        let fake = try FakeGH([("api user", "ana\n")])
        defer { fake.remove() }
        #expect(try #require(GistSyncClient(ghPath: fake.path)).login() == "ana")
        let empty = try FakeGH([("api user", "\n")])
        defer { empty.remove() }
        #expect(throws: GistSyncError.invalidResponse) { try GistSyncClient(ghPath: empty.path)?.login() }
    }

    @Test func findReturnsTheFirstId() throws {
        let fake = try FakeGH([("api gists --paginate", "abc123\nold456\n")])
        defer { fake.remove() }
        #expect(try #require(GistSyncClient(ghPath: fake.path)).find() == "abc123")
        let none = try FakeGH([("api gists --paginate", "")])
        defer { none.remove() }
        #expect(try #require(GistSyncClient(ghPath: none.path)).find() == nil)
    }

    @Test func aMissingGistIsNotFound() throws {
        let fake = try FakeGH([("api gists/gone", "FAIL:gh: Not Found (HTTP 404)")])
        defer { fake.remove() }
        #expect(throws: GistSyncError.notFound) { try GistSyncClient(ghPath: fake.path)?.read(id: "gone") }
    }

    @Test func firstSyncCreatesASecretGist() throws {
        let fake = try FakeGH([("api user", "ana\n"), ("api gists --paginate", ""), ("--method POST", #"{"id":"new1"}"#)])
        defer { fake.remove() }
        let local = HistoryBackup(entries: [entry(5)])
        let result = try #require(GistSyncClient(ghPath: fake.path)).sync(local, knownID: nil, knownLogin: nil, now: now)
        #expect(result.gistID == "new1" && result.login == "ana")
        #expect(fake.log.contains { $0.contains("--method POST") })
    }

    @Test func aKnownGistIsReadAndUpdatedWhenTheBackupLacksEntries() throws {
        let remote = HistoryBackup(entries: [entry(30)])
        let fake = try FakeGH([("api user", "ana\n"), ("--method PATCH", "{}"), ("api gists/known", gistJSON(remote))])
        defer { fake.remove() }
        let local = HistoryBackup(entries: [entry(5)])
        let result = try #require(GistSyncClient(ghPath: fake.path)).sync(local, knownID: "known", knownLogin: "ana", now: now)
        #expect(result.gistID == "known")
        #expect(result.plan.merged.entries.count == 2)
        #expect(fake.log.contains { $0.contains("gists/known --method PATCH") })
    }

    @Test func nothingIsWrittenWhenTheGistAlreadyHasEverything() throws {
        let both = HistoryBackup(entries: [entry(5)])
        let fake = try FakeGH([("api user", "ana\n"), ("api gists/known", gistJSON(both))])
        defer { fake.remove() }
        let result = try #require(GistSyncClient(ghPath: fake.path)).sync(both, knownID: "known", knownLogin: "ana", now: now)
        #expect(!result.plan.updateRemote)
        #expect(!fake.log.contains { $0.contains("PATCH") || $0.contains("POST") })
    }

    @Test func aGistFromAnotherAccountIsNotTrusted() throws {
        let remote = HistoryBackup(entries: [entry(5)])
        let fake = try FakeGH([("api user", "bia\n"), ("api gists --paginate", "mine9\n"), ("api gists/mine9", gistJSON(remote))])
        defer { fake.remove() }
        let result = try #require(GistSyncClient(ghPath: fake.path)).sync(remote, knownID: "known", knownLogin: "ana", now: now)
        #expect(result.gistID == "mine9" && result.login == "bia")
        #expect(!fake.log.contains { $0.contains("gists/known") })
    }

    @Test func aDeletedKnownGistFallsBackToSearchThenCreate() throws {
        let fake = try FakeGH([
            ("api user", "ana\n"), ("api gists/known", "FAIL:HTTP 404"), ("api gists --paginate", ""),
            ("--method POST", #"{"id":"fresh"}"#),
        ])
        defer { fake.remove() }
        let result = try #require(GistSyncClient(ghPath: fake.path)).sync(
            HistoryBackup(entries: [entry(5)]), knownID: "known", knownLogin: "ana", now: now)
        #expect(result.gistID == "fresh")
    }

    @Test func createWithoutAnIdInTheAnswerFails() throws {
        let fake = try FakeGH([("--method POST", "{}")])
        defer { fake.remove() }
        #expect(throws: GistSyncError.invalidResponse) { try GistSyncClient(ghPath: fake.path)?.create(HistoryBackup()) }
    }

    @Test func pureHelpers() throws {
        #expect(GistSyncClient.firstID("\n  a1 \nb2") == "a1")
        #expect(GistSyncClient.firstID("  \n") == nil)
        #expect(GistSyncClient.url(id: "a1")?.absoluteString == "https://gist.github.com/a1")
        let created = try #require(JSONSerialization.jsonObject(with: GistSyncClient.body(HistoryBackup(), create: true)) as? [String: Any])
        #expect(created["public"] as? Bool == false)
        #expect((created["description"] as? String)?.hasPrefix("Dr Island") == true)
        let updated = try #require(
            JSONSerialization.jsonObject(with: GistSyncClient.body(HistoryBackup(), create: false)) as? [String: Any])
        #expect(updated["public"] == nil)
    }

    @Test func parseGistRejectsMissingTruncatedAndBrokenFiles() throws {
        #expect(throws: GistSyncError.notFound) { try GistSyncClient.parseGist(Data(#"{"files":{}}"#.utf8)) }
        let truncated = #"{"files":{"dr-island-sync.json":{"truncated":true,"content":"x"}}}"#
        #expect(throws: GistSyncError.truncated) { try GistSyncClient.parseGist(Data(truncated.utf8)) }
        let broken = #"{"files":{"dr-island-sync.json":{"content":"nope"}}}"#
        #expect(throws: GistSyncError.invalidResponse) { try GistSyncClient.parseGist(Data(broken.utf8)) }
    }

    @Test func settingsAreReadFromTheGistAndWrittenWithAPatch() throws {
        let backup = SettingsBackup(
            updatedAt: Date(timeIntervalSince1970: 1_800_000_000), device: "mac", values: ["islandTheme": .string("aurora")])
        let gist = String(decoding: GistSyncClient.settingsBody(backup), as: UTF8.self)
        let fake = try FakeGH([("--method PATCH", "{}"), ("api gists/g1", gist), ("api gists/g2", #"{"files":{}}"#)])
        defer { fake.remove() }
        let client = try #require(GistSyncClient(ghPath: fake.path))
        #expect(try client.readSettings(id: "g1") == backup)
        #expect(try client.readSettings(id: "g2") == nil)
        try client.updateSettings(id: "g1", backup)
        #expect(fake.log.last == "api gists/g1 --method PATCH --input -")
    }

    @Test func settingsThatCannotBeReadAreAnInvalidResponse() throws {
        #expect(throws: GistSyncError.invalidResponse) { try GistSyncClient.parseSettings(Data("[]".utf8)) }
        let broken = #"{"files":{"dr-island-settings.json":{"content":"nope"}}}"#
        #expect(throws: GistSyncError.invalidResponse) { try GistSyncClient.parseSettings(Data(broken.utf8)) }
        let truncated = #"{"files":{"dr-island-settings.json":{"truncated":true}}}"#
        #expect(throws: GistSyncError.truncated) { try GistSyncClient.parseSettings(Data(truncated.utf8)) }
    }
}
