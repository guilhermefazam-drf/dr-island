import DrIslandCore
import Foundation

/// What `IslandView` derives from stored JSON, kept between renders: its body reads the layout dozens of times and the
/// alert history several times per frame, and decoding them each time showed up while the island animates.
@MainActor
final class IslandViewCache {
    struct DayKey: Equatable { let json: String; let day: Date }
    struct SinceKey: Equatable { let json: String; let since: Double }

    let layout = Memo<String, IslandLayoutConfig>()
    let alerts = Memo<String, [AlertEntry]>()
    let todayCounts = Memo<DayKey, [Int]>()
    let briefing = Memo<SinceKey, [AlertEntry]>()
    /// Rechecked every minute too, so an app removed from disk drops out of the dock.
    let shortcuts = Memo<String, [DevShortcut]>(maxAge: 60)
}
