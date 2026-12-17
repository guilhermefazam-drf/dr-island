import Foundation
import Testing

@testable import DrIslandCore

@Suite struct MemoTests {
    @Test func computesOncePerKey() {
        let memo = Memo<String, Int>()
        var calls = 0
        let count = { (s: String) -> Int in
            calls += 1; return s.count
        }
        #expect(memo.value(for: "abc", count) == 3)
        #expect(memo.value(for: "abc", count) == 3)
        #expect(calls == 1)
        #expect(memo.value(for: "abcd", count) == 4)
        #expect(calls == 2)
        #expect(memo.value(for: "abc", count) == 3)
        #expect(calls == 3)
    }

    @Test func recomputesAfterMaxAge() {
        let memo = Memo<String, Int>(maxAge: 60)
        var calls = 0
        let start = Date(timeIntervalSince1970: 1_000_000)
        let count = { (s: String) -> Int in
            calls += 1; return s.count
        }
        _ = memo.value(for: "a", now: start, count)
        _ = memo.value(for: "a", now: start.addingTimeInterval(59), count)
        #expect(calls == 1)
        _ = memo.value(for: "a", now: start.addingTimeInterval(61), count)
        #expect(calls == 2)
    }
}
