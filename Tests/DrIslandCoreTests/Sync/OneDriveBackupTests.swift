import Foundation
import Testing

@testable import DrIslandCore

@Suite struct OneDriveBackupTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func temporaryFolder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("dr-island-tests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func entry(_ minutesAgo: Double) -> AlertEntry {
        AlertEntry(date: now.addingTimeInterval(-minutesAgo * 60), kind: .approved, prID: "pr\(minutesAgo)", ref: "#1", message: "GIT - x")
    }

    @Test func fileNameIsASlugOfTheDevice() {
        #expect(OneDriveBackup.fileName(device: "MacBook Pro de Ana") == "dr-island-historico-macbook-pro-de-ana.json")
        #expect(OneDriveBackup.fileName(device: "  !!  ") == "dr-island-historico-mac.json")
        #expect(OneDriveBackup.fileName(device: "") == "dr-island-historico-mac.json")
    }

    @Test func folderSitsInsideTheRoot() {
        let root = URL(fileURLWithPath: "/tmp/OneDrive-Empresa")
        #expect(OneDriveBackup.folder(root: root).path == "/tmp/OneDrive-Empresa/Dr Island")
    }

    @Test func workRootsComeBeforeThePersonalOne() throws {
        let storage = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: storage) }
        for name in ["OneDrive-Personal", "OneDrive-Zeta", "OneDrive-Acme", "Dropbox", "iCloud"] {
            try FileManager.default.createDirectory(at: storage.appendingPathComponent(name), withIntermediateDirectories: true)
        }
        let names = OneDriveBackup.roots(in: storage).map(\.lastPathComponent)
        #expect(names == ["OneDrive-Acme", "OneDrive-Zeta", "OneDrive-Personal"])
    }

    @Test func noRootsWhenTheFolderIsMissing() {
        #expect(OneDriveBackup.roots(in: URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")).isEmpty)
    }

    @Test func nothingToReadBeforeTheFirstWrite() throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        #expect(OneDriveBackup.read(folder: folder, now: now) == nil)
    }

    @Test func eachMacWritesItsOwnFileAndReadingMergesThem() throws {
        let folder = try temporaryFolder().appendingPathComponent("Dr Island")
        defer { try? FileManager.default.removeItem(at: folder.deletingLastPathComponent()) }
        let mine = entry(10), theirs = entry(20)
        try OneDriveBackup.write(HistoryBackup(entries: [mine]), folder: folder, device: "Mac A")
        try OneDriveBackup.write(HistoryBackup(entries: [theirs]), folder: folder, device: "Mac B")
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(files == ["dr-island-historico-mac-a.json", "dr-island-historico-mac-b.json"])
        let merged = try #require(OneDriveBackup.read(folder: folder, now: now))
        #expect(merged.entries.map(\.id) == [mine.id, theirs.id])
    }

    @Test func aHalfSyncedFileIsSkipped() throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("{ not json".utf8).write(to: folder.appendingPathComponent("dr-island-historico-broken.json"))
        #expect(OneDriveBackup.read(folder: folder, now: now) == nil)
        try OneDriveBackup.write(HistoryBackup(entries: [entry(5)]), folder: folder, device: "ok")
        #expect(try #require(OneDriveBackup.read(folder: folder, now: now)).entries.count == 1)
    }

    @Test func syncWritesOnlyWhenTheBackupLacksSomething() throws {
        let folder = try temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let local = HistoryBackup(entries: [entry(5)])
        let first = try OneDriveBackup.sync(local, folder: folder, device: "Mac", now: now)
        #expect(first.updateRemote)
        let file = folder.appendingPathComponent(OneDriveBackup.fileName(device: "Mac"))
        let written = try Data(contentsOf: file)
        let second = try OneDriveBackup.sync(local, folder: folder, device: "Mac", now: now)
        #expect(!second.updateRemote)
        #expect(try Data(contentsOf: file) == written)
    }
}
