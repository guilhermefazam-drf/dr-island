import Foundation
import DrIslandCore

/// Reads Claude Code transcripts from `~/.claude/projects` (read-only) and groups them into 5h session blocks.
/// Parsed entries are cached per file (path + modification date + size), so repeated scans only re-read the
/// transcripts that changed, normally just the active session's. A transcript that only grew (Claude Code appends)
/// is read from where the last scan stopped, not from the start: the active one can be tens of MB.
enum LocalUsageScanner {
    /// Enough history to infer a "biggest session" limit without scanning the whole archive.
    static let historyDays = 14

    private struct CachedFile {
        let modified: Date
        let size: Int
        /// Bytes parsed so far: up to the last complete line.
        let offset: Int
        let entries: [LogEntry]
    }

    private final class Cache: @unchecked Sendable {
        private let lock = NSLock()
        private var files: [String: CachedFile] = [:]

        func get(_ path: String) -> CachedFile? {
            lock.lock(); defer { lock.unlock() }
            return files[path]
        }

        func set(_ path: String, _ file: CachedFile) {
            lock.lock(); defer { lock.unlock() }
            files[path] = file
        }

        func prune(keeping paths: Set<String>) {
            lock.lock(); defer { lock.unlock() }
            files = files.filter { paths.contains($0.key) }
        }
    }

    private static let cache = Cache()

    static func scan(now: Date = Date()) async -> [UsageBlock] {
        LocalUsageEstimator.blocks(from: await entries(now: now))
    }

    /// Every response of the last `historyDays`, for blocks and for cost summaries.
    static func entries(now: Date = Date()) async -> [LogEntry] {
        await Task.detached(priority: .utility) { scanSync(now: now) }.value
    }

    private static func scanSync(now: Date) -> [LogEntry] {
        let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/projects")
        let cutoff = now.addingTimeInterval(-Double(historyDays) * 86_400)
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isRegularFileKey, .fileSizeKey]
        guard let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: keys) else { return [] }
        var entries: [LogEntry] = []
        var seenPaths = Set<String>()
        for case let url as URL in files where url.pathExtension == "jsonl" {
            let values = try? url.resourceValues(forKeys: Set(keys))
            guard values?.isRegularFile == true, let modified = values?.contentModificationDate, modified >= cutoff else { continue }
            let size = values?.fileSize ?? 0
            seenPaths.insert(url.path)
            let cached = cache.get(url.path)
            if let cached, cached.modified == modified, cached.size == size {
                entries += cached.entries
            } else if let cached, size >= cached.size, let tail = read(url, from: cached.offset) {
                let parsed = LogLineParser.parseCompleteLines(tail, since: cutoff)
                let all = cached.entries + parsed.entries
                cache.set(url.path, CachedFile(modified: modified, size: size, offset: cached.offset + parsed.consumed, entries: all))
                entries += all
            } else if let data = try? Data(contentsOf: url, options: .mappedIfSafe) {
                // New, or shorter than before (rewritten): parse it whole.
                let parsed = LogLineParser.parseCompleteLines(data, since: cutoff)
                cache.set(url.path, CachedFile(modified: modified, size: size, offset: parsed.consumed, entries: parsed.entries))
                entries += parsed.entries
            }
        }
        cache.prune(keeping: seenPaths)
        // The cutoff moves forward between scans, so drop cached entries that fell out of the window.
        return entries.filter { $0.timestamp >= cutoff }
    }

    /// The bytes of `url` from `offset` to the end.
    private static func read(_ url: URL, from offset: Int) -> Data? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard (try? handle.seek(toOffset: UInt64(offset))) != nil else { return nil }
        return try? handle.readToEnd() ?? Data()
    }
}
