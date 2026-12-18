import Foundation
import Testing

@testable import DrIslandCore

@Suite struct GitHubTokenTests {
    @Test func environmentCarriesTheTokenAsGHToken() {
        let env = GitHubClient.environment(token: "github_pat_abc", base: [:])
        #expect(env["GH_TOKEN"] == "github_pat_abc")
        #expect(env["GH_PROMPT_DISABLED"] == "1" && env["NO_COLOR"] == "1" && env["GH_NO_UPDATE_NOTIFIER"] == "1")
        #expect(env["PATH"]?.contains("/opt/homebrew/bin") == true)
    }

    @Test func theTokenIsTrimmedAndBlankMeansNone() {
        #expect(GitHubClient.environment(token: "  tok\n", base: [:])["GH_TOKEN"] == "tok")
        #expect(GitHubClient.environment(token: "   ", base: [:])["GH_TOKEN"] == nil)
        #expect(GitHubClient.environment(token: "", base: [:])["GH_TOKEN"] == nil)
        #expect(GitHubClient.environment(token: nil, base: [:])["GH_TOKEN"] == nil)
    }

    @Test func aTokenInheritedFromTheLaunchEnvironmentIsNeverUsed() {
        let base = ["GH_TOKEN": "inherited", "GITHUB_TOKEN": "inherited2", "HOME": "/Users/x"]
        let without = GitHubClient.environment(token: nil, base: base)
        #expect(without["GH_TOKEN"] == nil && without["GITHUB_TOKEN"] == nil && without["HOME"] == "/Users/x")
        #expect(GitHubClient.environment(token: "mine", base: base)["GH_TOKEN"] == "mine")
        #expect(GitHubClient.environment(token: "mine", base: base)["GITHUB_TOKEN"] == nil)
    }

    @Test func optionsDefaultToNoToken() {
        #expect(GitHubClient.Options().token == nil)
        #expect(GitHubClient.Options(token: "t").token == "t")
    }

    /// A fake `gh` that prints the `GH_TOKEN` it was started with.
    private func fakeGH() throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("fake-gh-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let path = directory.appendingPathComponent("gh")
        try "#!/bin/bash\nprintf '%s' \"${GH_TOKEN:-none}\"\n".write(to: path, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path.path)
        return path
    }

    @Test func runHandsTheTokenToTheProcess() throws {
        let gh = try fakeGH()
        defer { try? FileManager.default.removeItem(at: gh.deletingLastPathComponent()) }
        #expect(String(decoding: try GitHubClient.run(gh.path, ["api", "user"], token: "pat123"), as: UTF8.self) == "pat123")
        #expect(String(decoding: try GitHubClient.run(gh.path, ["api", "user"]), as: UTF8.self) == "none")
    }
}
