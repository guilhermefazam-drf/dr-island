import Foundation
import Testing

@testable import DrIslandCore

@Suite struct BugFlowTests {
    private var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    private func date(_ iso: String) -> Date { SprintParser.parseDate(iso)! }
    // Friday 2026-10-30: the current week starts on Monday 2026-10-26.
    private let now = SprintParser.parseDate("2026-10-30T12:00:00.000Z")!

    @Test func weeksStartOnMondayAndTheLastOneIsThisWeek() {
        let result = BugFlow.compute([], openNow: 0, now: now, calendar: calendar)
        #expect(result.weeks.count == 8)
        #expect(result.weeks.last?.start == date("2026-10-26T00:00:00.000Z"))
        #expect(result.weeks.first?.start == date("2026-09-07T00:00:00.000Z"))
    }

    @Test func countsCreatedAndResolvedInTheirOwnWeek() {
        let bugs = [
            // this week, resolved this week
            BugRecord(key: "B-1", created: date("2026-10-27T10:00:00.000Z"), resolved: date("2026-10-29T10:00:00.000Z")),
            // last week, resolved this week
            BugRecord(key: "B-2", created: date("2026-10-20T10:00:00.000Z"), resolved: date("2026-10-27T09:00:00.000Z")),
            BugRecord(key: "B-3", created: date("2026-10-21T10:00:00.000Z"), resolved: nil),
        ]
        let weeks = BugFlow.compute(bugs, openNow: 1, now: now, calendar: calendar).weeks
        #expect(weeks[7].created == 1 && weeks[7].resolved == 2)
        #expect(weeks[6].created == 2 && weeks[6].resolved == 0)
    }

    @Test func bugsOlderThanTheWindowAreIgnored() {
        let old = BugRecord(key: "B-1", created: date("2026-01-05T10:00:00.000Z"), resolved: date("2026-01-06T10:00:00.000Z"))
        let result = BugFlow.compute([old], openNow: 0, now: now, calendar: calendar)
        #expect(result.weeks.allSatisfy { $0.created == 0 && $0.resolved == 0 })
        #expect(result.medianDaysToResolve == nil)
    }

    @Test func medianDaysToResolve() {
        let bugs = [
            BugRecord(key: "B-1", created: date("2026-10-26T00:00:00.000Z"), resolved: date("2026-10-27T00:00:00.000Z")),  // 1 day
            BugRecord(key: "B-2", created: date("2026-10-20T00:00:00.000Z"), resolved: date("2026-10-27T00:00:00.000Z")),  // 7 days
            BugRecord(key: "B-3", created: date("2026-10-23T00:00:00.000Z"), resolved: date("2026-10-27T00:00:00.000Z")),  // 4 days
        ]
        #expect(BugFlow.compute(bugs, openNow: 0, now: now, calendar: calendar).medianDaysToResolve == 4)
    }

    @Test func openCountIsPassedThrough() {
        let result = BugFlow.compute([], openNow: 137, now: now, calendar: calendar)
        #expect(result.openNow == 137)
    }
}
