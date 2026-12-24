import Foundation
import Testing

@testable import DrIslandCore

@Suite struct LocalUsageTests {
    private func date(_ iso: String) -> Date { LogLineParser.parseTimestamp(iso)! }

    @Test func parsesTimestamps() {
        #expect(LogLineParser.parseTimestamp("1970-01-01T00:00:00Z")?.timeIntervalSince1970 == 0)
        #expect(LogLineParser.parseTimestamp("2026-10-17T10:37:59.007Z")?.timeIntervalSince1970 == 1_792_233_479.007)
        #expect(LogLineParser.parseTimestamp("2024-02-29T23:59:59Z")?.timeIntervalSince1970 == 1_709_251_199)
        #expect(LogLineParser.parseTimestamp("2026-10-17T10:37:59+01:00") == nil)
        #expect(LogLineParser.parseTimestamp("garbage") == nil)
    }

    @Test func timestampMatchesFoundation() {
        let formatter = ISO8601DateFormatter()
        for text in ["2000-03-01T00:00:00Z", "2026-12-31T23:59:59Z", "2025-01-01T12:30:15Z"] {
            #expect(LogLineParser.parseTimestamp(text) == formatter.date(from: text))
        }
    }

    @Test func parsesAssistantLine() {
        let line =
            #"{"type":"assistant","timestamp":"2026-10-17T10:00:00.000Z","requestId":"req_1","message":{"id":"msg_A","content":[{"type":"text","text":"has \"usage\":{ inside"}],"usage":{"input_tokens":2,"cache_creation_input_tokens":100,"cache_read_input_tokens":5000,"output_tokens":10,"iterations":[{"input_tokens":2,"output_tokens":10}]}}}"#
        let entry = LogLineParser.parse(line: Data(line.utf8))
        #expect(entry?.tokens == 112)  // input + output + cache creation, not cache reads
        #expect(entry?.key == "msg_A|req_1")
    }

    @Test func readsOnlyCompleteLinesSoAGrowingFileCanResume() {
        func line(_ id: String) -> String {
            #"{"type":"assistant","timestamp":"2026-10-17T10:00:00Z","requestId":"r","message":{"id":"msg_\#(id)","usage":{"input_tokens":1,"output_tokens":1}}}"#
        }
        let since = Date(timeIntervalSince1970: 0)
        let written = line("A") + "\n" + line("B") + "\n" + String(line("C").prefix(30))  // C is still being written
        let first = LogLineParser.parseCompleteLines(Data(written.utf8), since: since)
        #expect(first.entries.map(\.key) == ["msg_A|r", "msg_B|r"])
        #expect(first.consumed == (line("A") + "\n" + line("B") + "\n").utf8.count)
        // The next scan reads from `consumed` and finds C whole.
        let grown = Data((written.dropLast(30) + line("C") + "\n").utf8)
        let rest = LogLineParser.parseCompleteLines(grown.dropFirst(first.consumed), since: since)
        #expect(rest.entries.map(\.key) == ["msg_C|r"])
        #expect(first.consumed + rest.consumed == grown.count)
        #expect(LogLineParser.parseCompleteLines(Data("no newline yet".utf8), since: since).consumed == 0)
    }

    @Test func ignoresLinesWithoutUsage() {
        #expect(LogLineParser.parse(line: Data(#"{"type":"user","timestamp":"2026-10-17T10:00:00Z"}"#.utf8)) == nil)
    }

    @Test func fileParsingHonoursCutoff() {
        let old =
            #"{"timestamp":"2026-01-01T00:00:00Z","requestId":"r0","message":{"id":"msg_0","usage":{"input_tokens":5,"output_tokens":5}}}"#
        let new =
            #"{"timestamp":"2026-10-17T00:00:00Z","requestId":"r1","message":{"id":"msg_1","usage":{"input_tokens":5,"output_tokens":5}}}"#
        let data = Data((old + "\n" + new + "\nnot json\n").utf8)
        let entries = LogLineParser.parse(file: data, since: date("2026-06-01T00:00:00Z"))
        #expect(entries.map(\.key) == ["msg_1|r1"])
    }

    /// The parser jumps from one usage marker to the next, so what lies between them must neither hide nor add an entry.
    @Test func fileParsingSkipsEverythingBetweenUsageLines() {
        func line(_ id: String, text: String = "olá, «sessão» 🎄") -> String {
            #"{"timestamp":"2026-10-17T10:00:00Z","requestId":"r","message":{"model":"m","id":"msg_\#(id)","content":"\#(text)","usage":{"input_tokens":1,"output_tokens":2}}}"#
        }
        let user = #"{"type":"user","timestamp":"2026-10-17T10:00:00Z","message":"sem uso"}"#
        let broken = #"{"timestamp":"2026-10-17T10:00:00Z","message":{"id":"msg_X","usage":{"input_tokens":1"#
        let noTimestamp = #"{"message":{"id":"msg_Y","usage":{"input_tokens":1,"output_tokens":2}}}"#
        // The broken line's object must not be closed with braces from the line after it; the last line has no newline.
        let text = [user, line("A"), "", user, user, broken, line("B"), noTimestamp, line("C", text: ""), user, line("D")]
            .joined(separator: "\n")
        let entries = LogLineParser.parse(file: Data(text.utf8), since: Date(timeIntervalSince1970: 0))
        #expect(entries.map(\.key) == ["msg_A|r", "msg_B|r", "msg_C|r", "msg_D|r"])
        #expect(entries.allSatisfy { $0.tokens == 3 && $0.model == "m" })
    }

    @Test func fileParsingTakesEmptyDataAndSlices() {
        let since = Date(timeIntervalSince1970: 0)
        #expect(LogLineParser.parse(file: Data(), since: since).isEmpty)
        #expect(LogLineParser.parse(file: Data("\n\n".utf8), since: since).isEmpty)
        let line = #"{"timestamp":"2026-10-17T10:00:00Z","requestId":"r","message":{"id":"msg_A","usage":{"output_tokens":2}}}"#
        // A slice keeps its parent's indices: offsets must be relative to it.
        let slice = Data(("lixo\n" + line + "\n").utf8).dropFirst(5)
        #expect(LogLineParser.parse(file: slice, since: since).map(\.key) == ["msg_A|r"])
        #expect(LogLineParser.parse(line: slice.dropLast())?.key == "msg_A|r")
    }

    @Test func blocksDedupeAndSplitBy5Hours() {
        let e = { (iso: String, tokens: Int, key: String) in LogEntry(timestamp: self.date(iso), tokens: tokens, key: key) }
        let blocks = LocalUsageEstimator.blocks(from: [
            e("2026-10-17T10:20:00Z", 100, "a"), e("2026-10-17T10:20:00Z", 100, "a"),  // duplicate
            e("2026-10-17T12:00:00Z", 50, "b"),
            e("2026-10-17T15:30:00Z", 70, "c"),  // after 10:00 + 5h
        ])
        #expect(blocks.count == 2)
        #expect(blocks[0].tokens == 150)
        #expect(blocks[0].start == date("2026-10-17T10:00:00Z") && blocks[0].end == date("2026-10-17T15:00:00Z"))
        #expect(blocks[1].start == date("2026-10-17T15:00:00Z") && blocks[1].tokens == 70)
    }

    @Test func estimateUsesHistoryThenCalibrationThenManual() {
        let blocks = [
            UsageBlock(
                start: date("2026-10-16T10:00:00Z"), end: date("2026-10-16T15:00:00Z"), tokens: 1000,
                lastActivity: date("2026-10-16T14:00:00Z")),
            UsageBlock(
                start: date("2026-10-17T10:00:00Z"), end: date("2026-10-17T15:00:00Z"), tokens: 250,
                lastActivity: date("2026-10-17T11:00:00Z")),
        ]
        let now = date("2026-10-17T12:00:00Z")
        let history = LocalUsageEstimator.estimate(blocks: blocks, now: now)
        #expect(history.limitSource == .history && history.fraction == 0.25 && history.sessionResetsAt == date("2026-10-17T15:00:00Z"))
        let calibrated = LocalUsageEstimator.estimate(blocks: blocks, now: now, calibratedLimit: 500)
        #expect(calibrated.limitSource == .calibrated && calibrated.fraction == 0.5)
        let manual = LocalUsageEstimator.estimate(blocks: blocks, now: now, manualLimit: 2000, calibratedLimit: 500)
        #expect(manual.limitSource == .manual && manual.fraction == 0.125)
    }

    @Test func noActiveBlockMeansZeroAndNoLimitMeansUnknown() {
        let old = [
            UsageBlock(
                start: date("2026-10-10T10:00:00Z"), end: date("2026-10-10T15:00:00Z"), tokens: 800,
                lastActivity: date("2026-10-10T11:00:00Z"))
        ]
        let idle = LocalUsageEstimator.estimate(blocks: old, now: date("2026-10-17T12:00:00Z"))
        #expect(idle.sessionTokens == 0 && idle.fraction == 0 && idle.sessionResetsAt == nil)
        let none = LocalUsageEstimator.estimate(blocks: [], now: Date())
        #expect(none.fraction == nil && none.limitSource == .unknown)
    }

    @Test func calibration() {
        #expect(LocalUsageEstimator.calibratedLimit(realPercent: 50, localTokens: 1000) == 2000)
        #expect(LocalUsageEstimator.calibratedLimit(realPercent: 1, localTokens: 1000) == nil)
        #expect(LocalUsageEstimator.calibratedLimit(realPercent: 50, localTokens: 0) == nil)
    }
}
