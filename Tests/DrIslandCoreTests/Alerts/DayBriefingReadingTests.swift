import Foundation
import Testing

@testable import DrIslandCore

@Suite struct DayBriefingReadingTests {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Lisbon")!
        return c
    }()
    private func at(_ h: Int, _ m: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: h, minute: m))!
    }

    @Test func aGoodReadingCounts() {
        #expect(DayBriefing.readingCounts(usable: true, failingSince: nil, now: at(9), calendar: cal))
    }

    @Test func aFailedReadingDoesNotCountAtFirst() {
        #expect(!DayBriefing.readingCounts(usable: false, failingSince: at(9), now: at(9, 5), calendar: cal))
    }

    @Test func aSourceFailingForHalfAnHourIsGivenUpOn() {
        #expect(DayBriefing.readingCounts(usable: false, failingSince: at(9), now: at(9, 30), calendar: cal))
    }

    @Test func failuresFromBeforeTheDayStartCountFromTheDayStart() {
        // Failing since last night: the half hour only starts at 05:00, not at once.
        #expect(!DayBriefing.readingCounts(usable: false, failingSince: at(1), now: at(5, 10), calendar: cal))
        #expect(DayBriefing.readingCounts(usable: false, failingSince: at(1), now: at(5, 30), calendar: cal))
    }
}

@Suite struct DayBriefingEmptyRetryTests {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Lisbon")!
        return c
    }()
    // 22/12/2026 is a Tuesday, 21 a Monday, 20 a Sunday.
    private func day(_ d: Int, _ h: Int = 9) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: h))!
    }

    @Test func emptyAfterAWorkdayIsRetriedOnce() {
        #expect(DayBriefing.retriesEmpty(lastRetry: nil, now: day(22), calendar: cal))
    }

    @Test func notRetriedTwiceTheSameDay() {
        #expect(!DayBriefing.retriesEmpty(lastRetry: day(22, 8), now: day(22, 9), calendar: cal))
    }

    @Test func aRetryFromAnotherDayDoesNotCount() {
        #expect(DayBriefing.retriesEmpty(lastRetry: day(21), now: day(22), calendar: cal))
    }

    @Test func emptyAfterAWeekendDayIsAccepted() {
        // Monday: the day before is Sunday, so an empty briefing is believable.
        #expect(!DayBriefing.retriesEmpty(lastRetry: nil, now: day(21), calendar: cal))
    }
}

@Suite struct DayBriefingManualTests {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Lisbon")!
        return c
    }()
    private func at(_ day: Int, _ h: Int, _ m: Int = 0) -> Date {
        cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: h, minute: m))!
    }

    @Test func theButtonShowsTheWholeDayEvenRightAfterTheIslandWasSeen() {
        #expect(DayBriefing.manualSince(lastSeen: at(22, 19, 4), now: at(22, 19, 5), calendar: cal) == at(22, 0))
    }

    @Test func itGoesFurtherBackWhenTheIslandWasNotSeenToday() {
        #expect(DayBriefing.manualSince(lastSeen: at(18, 18), now: at(22, 9), calendar: cal) == at(18, 18))
        #expect(DayBriefing.manualSince(lastSeen: nil, now: at(22, 9), calendar: cal) == at(21, 9))
    }

    @Test func theStartOfTodayReadsAsToday() {
        #expect(DayBriefing.sinceLabel(at(22, 0), now: at(22, 19), calendar: cal) == "Hoje")
    }
}
