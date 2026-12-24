import Foundation

/// One assistant response found in a Claude Code transcript (`~/.claude/projects/**/*.jsonl`).
public struct LogEntry: Equatable, Sendable {
    public let timestamp: Date
    public let tokens: Int
    /// `message.id` + `requestId`: the same response is logged once per content block, so this dedupes them.
    public let key: String
    /// The parts of `tokens` plus cache reads, and the model, for cost estimates.
    public let input: Int, output: Int, cacheWrite: Int, cacheRead: Int
    public let model: String

    public init(
        timestamp: Date, tokens: Int, key: String, input: Int = 0, output: Int = 0, cacheWrite: Int = 0, cacheRead: Int = 0,
        model: String = ""
    ) {
        self.timestamp = timestamp; self.tokens = tokens; self.key = key
        self.input = input; self.output = output; self.cacheWrite = cacheWrite; self.cacheRead = cacheRead; self.model = model
    }
}

public enum LogLineParser {
    private static let usageMarker: StaticString = "\"usage\":{"
    private static let newline: UInt8 = 0x0A

    /// Targeted extraction over the raw bytes: transcripts are huge, so neither full-line JSON parsing nor turning each
    /// line into a `String` is affordable (a launch reads two weeks of them, easily 1 GB).
    /// Counts input + output + cache-creation tokens (cache reads are far cheaper against the limit).
    public static func parse(line: Data) -> LogEntry? {
        line.withUnsafeBytes { bytes in
            offset(of: usageMarker, in: bytes).flatMap { parse(line: bytes, usageAt: $0) }
        }
    }

    public static func parse(file data: Data, since cutoff: Date) -> [LogEntry] {
        var entries: [LogEntry] = []
        data.withUnsafeBytes { bytes in
            var position = 0
            // From one usage marker to the next: the lines without one (most of the file) are never split or copied.
            while let found = offset(of: usageMarker, in: UnsafeRawBufferPointer(rebasing: bytes[position...])) {
                let marker = position + found
                var start = marker
                while start > position, bytes[start - 1] != newline { start -= 1 }
                let end = offset(of: newline, in: bytes, from: marker) ?? bytes.count
                // Drained per line: the Foundation temporaries of a whole transcript would otherwise pile up.
                autoreleasepool {
                    let line = UnsafeRawBufferPointer(rebasing: bytes[start..<end])
                    if let entry = parse(line: line, usageAt: marker - start), entry.timestamp >= cutoff { entries.append(entry) }
                }
                position = min(end + 1, bytes.count)
            }
        }
        return entries
    }

    private static func parse(line: UnsafeRawBufferPointer, usageAt marker: Int) -> LogEntry? {
        guard let usageObject = balancedObject(in: line, from: marker + usageMarker.utf8CodeUnitCount - 1),
            let usage = (try? JSONSerialization.jsonObject(with: usageObject)) as? [String: Any],
            let stamp = string(after: "\"timestamp\":\"", in: line),
            let timestamp = parseTimestamp(stamp)
        else { return nil }
        func number(_ key: String) -> Int { (usage[key] as? NSNumber)?.intValue ?? 0 }
        let tokens = number("input_tokens") + number("output_tokens") + number("cache_creation_input_tokens")
        guard tokens > 0 else { return nil }
        let messageID = string(after: "\"id\":\"msg_", in: line).map { "msg_" + $0 } ?? ""
        let requestID = string(after: "\"requestId\":\"", in: line) ?? ""
        let key = messageID.isEmpty && requestID.isEmpty ? "\(timestamp.timeIntervalSince1970)-\(tokens)" : messageID + "|" + requestID
        return LogEntry(
            timestamp: timestamp, tokens: tokens, key: key,
            input: number("input_tokens"), output: number("output_tokens"),
            cacheWrite: number("cache_creation_input_tokens"), cacheRead: number("cache_read_input_tokens"),
            model: string(after: "\"model\":\"", in: line) ?? "")
    }

    /// Parses only the complete lines of `chunk` (up to its last newline) and says how many bytes that was, so a
    /// transcript still being written can be read again later from there, without the half-written last line.
    public static func parseCompleteLines(_ chunk: Data, since cutoff: Date) -> (entries: [LogEntry], consumed: Int) {
        guard let lastNewline = chunk.lastIndex(of: 0x0A) else { return ([], 0) }
        let complete = chunk[chunk.startIndex...lastNewline]
        // The slice is passed as it is: copying it would duplicate the whole transcript in memory.
        return (parse(file: complete, since: cutoff), complete.count)
    }

    /// Where `marker` first appears in `bytes`.
    private static func offset(of marker: StaticString, in bytes: UnsafeRawBufferPointer) -> Int? {
        guard let base = bytes.baseAddress,
            let found = memmem(base, bytes.count, marker.utf8Start, marker.utf8CodeUnitCount)
        else { return nil }
        return base.distance(to: UnsafeRawPointer(found))
    }

    private static func offset(of byte: UInt8, in bytes: UnsafeRawBufferPointer, from start: Int) -> Int? {
        guard let base = bytes.baseAddress, let found = memchr(base + start, Int32(byte), bytes.count - start) else { return nil }
        return base.distance(to: UnsafeRawPointer(found))
    }

    /// The text between `marker` and the next quote.
    private static func string(after marker: StaticString, in line: UnsafeRawBufferPointer) -> String? {
        guard let found = offset(of: marker, in: line) else { return nil }
        let start = found + marker.utf8CodeUnitCount
        guard let end = offset(of: 0x22, in: line, from: start) else { return nil }
        return String(decoding: line[start..<end], as: UTF8.self)
    }

    /// Returns the `{…}` object starting at `start` (index of the opening brace), honouring nesting and strings.
    private static func balancedObject(in line: UnsafeRawBufferPointer, from start: Int) -> Data? {
        var depth = 0, inString = false, escaped = false
        for index in start..<line.count {
            let byte = line[index]
            if inString {
                if escaped { escaped = false } else if byte == 0x5C { escaped = true } else if byte == 0x22 { inString = false }
            } else if byte == 0x22 {
                inString = true
            } else if byte == 0x7B {
                depth += 1
            } else if byte == 0x7D {
                depth -= 1
                if depth == 0 { return Data(line[start...index]) }
            }
        }
        return nil
    }

    /// Parses `2026-10-17T10:37:59.007Z` without `ISO8601DateFormatter` (much faster over large logs).
    static func parseTimestamp(_ text: String) -> Date? {
        let u = Array(text.utf8)
        guard u.count >= 20, u[4] == 0x2D, u[7] == 0x2D, u[10] == 0x54, u[13] == 0x3A, u[16] == 0x3A else { return nil }
        func int(_ range: Range<Int>) -> Int? { Int(String(decoding: u[range], as: UTF8.self)) }
        guard let y = int(0..<4), let mo = int(5..<7), let d = int(8..<10),
            let h = int(11..<13), let mi = int(14..<16), let s = int(17..<19)
        else { return nil }
        var fraction = 0.0
        var cursor = 19
        if cursor < u.count, u[cursor] == 0x2E {
            var digits = ""
            cursor += 1
            while cursor < u.count, u[cursor] >= 0x30, u[cursor] <= 0x39 { digits.append(Character(UnicodeScalar(u[cursor]))); cursor += 1 }
            fraction = Double("0." + digits) ?? 0
        }
        // Only UTC ("Z") timestamps are produced by Claude Code; anything else is ignored.
        guard cursor < u.count, u[cursor] == 0x5A else { return nil }
        // Days since 1970-01-01 (Howard Hinnant's civil-from-days algorithm, inverted).
        let yy = mo <= 2 ? y - 1 : y
        let era = (yy >= 0 ? yy : yy - 399) / 400
        let yoe = yy - era * 400
        let doy = (153 * (mo + (mo > 2 ? -3 : 9)) + 2) / 5 + d - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        let days = era * 146_097 + doe - 719_468
        return Date(timeIntervalSince1970: Double(days * 86_400 + h * 3600 + mi * 60 + s) + fraction)
    }
}

public struct UsageBlock: Equatable, Sendable {
    public let start: Date
    public let end: Date
    public var tokens: Int
    public var lastActivity: Date
}

public struct LocalEstimate: Equatable, Sendable {
    public enum LimitSource: Equatable, Sendable { case manual, calibrated, history, unknown }

    public let sessionTokens: Int
    public let sessionResetsAt: Date?
    /// nil when no limit can be inferred yet.
    public let fraction: Double?
    public let limitTokens: Double?
    public let limitSource: LimitSource
}

public enum LocalUsageEstimator {
    public static let window: TimeInterval = 5 * 3600

    /// Groups entries into 5-hour session blocks (a block starts at the top of the hour of its first message).
    public static func blocks(from entries: [LogEntry]) -> [UsageBlock] {
        var seen = Set<String>()
        let unique = entries.filter { seen.insert($0.key).inserted }.sorted { $0.timestamp < $1.timestamp }
        var blocks: [UsageBlock] = []
        for entry in unique {
            if var current = blocks.last,
                entry.timestamp < current.end, entry.timestamp.timeIntervalSince(current.lastActivity) < window
            {
                current.tokens += entry.tokens
                current.lastActivity = entry.timestamp
                blocks[blocks.count - 1] = current
            } else {
                let hour = floor(entry.timestamp.timeIntervalSince1970 / 3600) * 3600
                let start = Date(timeIntervalSince1970: hour)
                blocks.append(
                    UsageBlock(start: start, end: start.addingTimeInterval(window), tokens: entry.tokens, lastActivity: entry.timestamp))
            }
        }
        return blocks
    }

    /// Limit priority: manual setting, then a calibration against a real API reading, then the biggest past block.
    public static func estimate(
        blocks: [UsageBlock], now: Date, manualLimit: Double? = nil, calibratedLimit: Double? = nil
    ) -> LocalEstimate {
        let active = blocks.last { $0.start <= now && now < $0.end }
        let tokens = active?.tokens ?? 0
        let historyLimit = blocks.filter { $0 != active }.map(\.tokens).max().map(Double.init)

        let limit: Double?
        let source: LocalEstimate.LimitSource
        if let manualLimit, manualLimit > 0 {
            limit = manualLimit; source = .manual
        } else if let calibratedLimit, calibratedLimit > 0 {
            limit = calibratedLimit; source = .calibrated
        } else if let historyLimit, historyLimit > 0 {
            limit = historyLimit; source = .history
        } else {
            limit = nil; source = .unknown
        }

        return LocalEstimate(
            sessionTokens: tokens,
            sessionResetsAt: active?.end,
            fraction: limit.map { min(Double(tokens) / $0, 1) },
            limitTokens: limit,
            limitSource: source
        )
    }

    /// Tokens that correspond to 100% of the session, from a real API percentage and the local token count.
    /// Ignores very low readings, where rounding makes the ratio meaningless.
    public static func calibratedLimit(realPercent: Double, localTokens: Int) -> Double? {
        guard realPercent >= 3, localTokens > 0 else { return nil }
        return Double(localTokens) / (realPercent / 100)
    }
}
