import DrIslandCore
import Foundation

/// The state of the day briefing, kept in the defaults so the island, the settings and the controller agree.
/// What it shows comes from `DayBriefing` over the alert history.
enum Briefing {
    private static var defaults: UserDefaults { .standard }

    static var isActive: Bool { defaults.bool(forKey: SettingsKey.briefingActive) }
    static var since: Date { Date(timeIntervalSince1970: defaults.double(forKey: SettingsKey.briefingSince)) }
    private static var lastSeen: Date? { date(SettingsKey.briefingLastSeen) }
    private static var lastShown: Date? { date(SettingsKey.briefingLastShown) }

    private static func date(_ key: String) -> Date? {
        let t = defaults.double(forKey: key)
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    /// Shows the briefing block from the «resumo» button: today, or since the island was last looked at if that is older.
    static func activate(now: Date = Date()) {
        defaults.set(
            DayBriefing.manualSince(lastSeen: lastSeen, now: now).timeIntervalSince1970, forKey: SettingsKey.briefingSince)
        defaults.set(true, forKey: SettingsKey.briefingActive)
    }

    /// Hides it and counts the island as seen from now on.
    static func dismiss(now: Date = Date()) {
        defaults.set(false, forKey: SettingsKey.briefingActive)
        defaults.set(now.timeIntervalSince1970, forKey: SettingsKey.briefingLastSeen)
    }

    /// The island closed after being open: what was in it has been seen. Held back while a briefing is waiting to be read.
    static func markSeen(now: Date = Date()) {
        guard !isActive else { return }
        defaults.set(now.timeIntervalSince1970, forKey: SettingsKey.briefingLastSeen)
    }

    /// The daily briefing, called whenever a source finishes a reading (`refreshes`: the last completed reading of each).
    /// On the first refresh of the day it lists what changed since the previous day's briefing and returns the summary
    /// for the mini island ("3 PRs · 2 Jira"). The day is used up even when nothing changed, so a later reading,
    /// relaunch or wake never runs it again until tomorrow; except once: an empty one after a workday is left for the
    /// island's next reading (`DayBriefing.retriesEmpty`), in case the overnight changes were not in the log yet.
    static func runDailyIfDue(refreshes: [Date], now: Date = Date()) -> String? {
        guard defaults.bool(forKey: SettingsKey.briefingAuto),
            DayBriefing.isDailyDue(lastShown: lastShown, refreshes: refreshes, now: now)
        else { return nil }
        let since = DayBriefing.dailySince(lastShown: lastShown, now: now)
        let entries = DayBriefing.entries(AlertLog.decode(defaults.string(forKey: SettingsKey.alertHistory)), since: since)
        if entries.isEmpty, DayBriefing.retriesEmpty(lastRetry: date(SettingsKey.briefingEmptyRetry), now: now) {
            defaults.set(now.timeIntervalSince1970, forKey: SettingsKey.briefingEmptyRetry)
            return nil
        }
        defaults.set(now.timeIntervalSince1970, forKey: SettingsKey.briefingLastShown)
        guard !entries.isEmpty else { return nil }
        defaults.set(since.timeIntervalSince1970, forKey: SettingsKey.briefingSince)
        defaults.set(true, forKey: SettingsKey.briefingActive)
        return DayBriefing.summary(entries)
    }
}
