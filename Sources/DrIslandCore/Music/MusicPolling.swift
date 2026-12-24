import Foundation

/// How often the music sources are read. Each reading starts a helper process and runs AppleScript, so the store reads
/// often only while the island is open (and once right away when it opens). Spotify and Music also say when they start,
/// pause or change track, which triggers a reading at once.
public enum MusicPolling {
    /// While the island is open on any screen.
    public static let open: TimeInterval = 4
    /// While it is closed and shows the music controls: browsers do not say when they stop.
    public static let playing: TimeInterval = 10
    /// While it is closed otherwise: enough to notice a browser that starts playing, and to know whether a track is
    /// loaded (the open island's height depends on it).
    public static let closed: TimeInterval = 30

    /// Seconds until the next reading; nil while the screens are asleep or locked (no reading until they wake).
    public static func interval(islandOpen: Bool, screensActive: Bool, showsPlaying: Bool = false) -> TimeInterval? {
        guard screensActive else { return nil }
        if islandOpen { return open }
        return showsPlaying ? playing : closed
    }

    /// What the players post to every app when playback starts, pauses, stops or changes track.
    public static let playerNotifications = ["com.spotify.client.PlaybackStateChanged", "com.apple.Music.playerInfo"]
}
