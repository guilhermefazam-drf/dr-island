import Foundation

/// Where a new alert goes, given what the island is doing when it arrives.
public enum PeekRoute: Equatable, Sendable {
    /// The mini island comes down with it.
    case show
    /// Kept until the island can show it (the settings preview is running, or a full-screen app is in front).
    case hold
    /// The island is open: shown as a notice inside it, so the user sees it now and not after closing.
    case insideOpenIsland
    /// Not worth showing (the launch splash when it cannot be seen).
    case drop

    public static func route(_ changes: [PRChange], expanded: Bool, previewing: Bool,
                             fullscreen: Bool, peekOverFullscreen: Bool) -> PeekRoute {
        guard !changes.isEmpty else { return .drop }
        let onlySplash = changes.allSatisfy { $0.kind == .splash }
        let heldForFullscreen = fullscreen && !peekOverFullscreen
        if previewing { return onlySplash && heldForFullscreen ? .drop : .hold }
        // An open island was opened by the user, so it is in view even over a full-screen app.
        if expanded { return onlySplash ? .drop : .insideOpenIsland }
        if heldForFullscreen { return onlySplash ? .drop : .hold }
        return .show
    }

    /// Adds `incoming` to the alerts already showing or waiting: one row per alert id (the newest wins), newest last,
    /// at most `limit` rows.
    public static func merge(_ current: [PRChange], _ incoming: [PRChange], limit: Int) -> [PRChange] {
        let ids = Set(incoming.map(\.id))
        return Array((current.filter { !ids.contains($0.id) } + incoming).suffix(limit))
    }
}
