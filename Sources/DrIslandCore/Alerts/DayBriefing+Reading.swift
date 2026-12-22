import Foundation

extension DayBriefing {
    /// How long the daily briefing waits for a source that keeps failing before it runs without it.
    public static let giveUpAfter: TimeInterval = 30 * 60

    /// Whether a source's reading lets the daily briefing run: a reading that worked (or had nothing to read) counts at
    /// once; a failed one (no network after a wake, a timeout) does not, so the briefing waits for the overnight changes,
    /// unless the source has kept failing for `giveUpAfter` since the day's start or since it began failing.
    public static func readingCounts(usable: Bool, failingSince: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        if usable { return true }
        guard let failingSince else { return false }
        let dayStart = calendar.date(bySettingHour: autoFromHour, minute: 0, second: 0, of: now) ?? now
        return now.timeIntervalSince(max(failingSince, dayStart)) >= giveUpAfter
    }

    /// Whether an empty daily briefing should be tried again on the island's next reading instead of using up the day:
    /// after a workday (the day before was not a weekend day) an empty log more likely means the overnight changes were
    /// not in yet. Only once per day (`lastRetry`: when it was last retried).
    public static func retriesEmpty(lastRetry: Date?, now: Date, calendar: Calendar = .current) -> Bool {
        if let lastRetry, calendar.isDate(lastRetry, inSameDayAs: now) { return false }
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: now) else { return false }
        return !calendar.isDateInWeekend(yesterday)
    }
}
