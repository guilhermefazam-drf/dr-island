import Foundation

/// How often the music sources are read. Each reading starts a helper process and runs AppleScript, and the track only
/// shows while the island is open, so the store reads often only then (and once right away when it opens).
public enum MusicPolling {
    /// While the island is open on any screen.
    public static let open: TimeInterval = 4
    /// While it is closed: only enough to know whether a track is loaded (the open island's height depends on it).
    public static let closed: TimeInterval = 30

    /// Seconds until the next reading; nil while the screens are asleep or locked (no reading until they wake).
    public static func interval(islandOpen: Bool, screensActive: Bool) -> TimeInterval? {
        guard screensActive else { return nil }
        return islandOpen ? open : closed
    }
}
