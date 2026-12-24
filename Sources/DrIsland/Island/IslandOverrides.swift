import DrIslandCore
import Foundation

/// Development aids read from the environment for one launch, on top of the saved settings (mainly for snapshots):
/// `DR_ISLAND_THEME`, `DR_ISLAND_DENSITY`, `DR_ISLAND_STYLE`, `DR_ISLAND_COLUMNS` (1–3),
/// `DR_ISLAND_TEXT` (text size, 100–140 %), `DR_ISLAND_SNAPSHOT_DELAY` (seconds, default 3)
/// `DR_ISLAND_PLACEMENT` ("top:0.85", "bottom:0.2": every screen behaves as one without a notch, at that place; never saved)
/// and `DR_ISLAND_NO_SPLASH=1` (no launch splash, so a render or a relaunch does not wait for it).
enum IslandOverrides {
    // Read once: the environment does not change while the app runs, and views read these on every render.
    private static let env: [String: String] = ProcessInfo.processInfo.environment

    static let theme: IslandTheme? = env["DR_ISLAND_THEME"].map(IslandTheme.init(stored:))
    static let density: IslandDensity? = env["DR_ISLAND_DENSITY"].flatMap(IslandDensity.init(rawValue:))
    static let style: IslandStyle? = env["DR_ISLAND_STYLE"].flatMap(IslandStyle.init(rawValue:))
    static let columns: Int? = env["DR_ISLAND_COLUMNS"].flatMap(Int.init).map { min(max($0, 1), IslandLayoutConfig.maxColumns) }
    static let textPercent: Double? = env["DR_ISLAND_TEXT"].flatMap(Double.init)
    static let noSplash = env["DR_ISLAND_NO_SPLASH"] == "1"
    /// The launch splash plays only from the bundled app (it needs the logo) and unless switched off.
    static var showsSplash: Bool { !noSplash && Brand.logo != nil }
    static let placement: IslandPlacement? = env["DR_ISLAND_PLACEMENT"].flatMap(IslandPlacement.parse)
    static let snapshotDelay: Double = env["DR_ISLAND_SNAPSHOT_DELAY"].flatMap(Double.init).map { max($0, 0) } ?? 3
}
