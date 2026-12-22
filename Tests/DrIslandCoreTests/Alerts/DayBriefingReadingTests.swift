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
