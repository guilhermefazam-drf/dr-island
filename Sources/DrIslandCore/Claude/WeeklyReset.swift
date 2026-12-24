import Foundation

/// Tells an early weekly reset (Anthropic resetting everyone's week, e.g. with a promotion) from the normal rollover.
public enum WeeklyReset {
    /// True when the previous reading's week had not reset yet (its date still ahead) and the new reading points to a
    /// different date: the week restarted before its time. Drift under an hour is ignored.
    public static func isEarly(previous: Date?, new: Date?, now: Date = Date()) -> Bool {
        guard let previous, let new, previous > now else { return false }
        return abs(new.timeIntervalSince(previous)) > 3600
    }
}
