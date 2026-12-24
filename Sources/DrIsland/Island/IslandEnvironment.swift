import DrIslandCore
import SwiftUI

private struct IslandPaletteKey: EnvironmentKey { static let defaultValue = IslandTheme.classico.palette }
private struct IslandMetricsKey: EnvironmentKey { static let defaultValue = IslandMetrics.forDensity(.regular) }
private struct IslandContentHiddenKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// The colour tokens of the island's theme; island views use these instead of literal colours.
    var islandPalette: IslandPalette {
        get { self[IslandPaletteKey.self] }
        set { self[IslandPaletteKey.self] = newValue }
    }

    /// The sizes for the island's density (card padding, row height, type…).
    var islandMetrics: IslandMetrics {
        get { self[IslandMetricsKey.self] }
        set { self[IslandMetricsKey.self] = newValue }
    }

    /// The content is not showing (the island is closed, or turned to its other page): it stays in the view tree, so
    /// clocks, progress bars and looping animations in it pause instead of redrawing something nobody sees.
    var islandContentHidden: Bool {
        get { self[IslandContentHiddenKey.self] }
        set { self[IslandContentHiddenKey.self] = newValue }
    }
}

extension Color {
    init(_ token: ThemeColor) {
        self.init(.sRGB, red: token.r, green: token.g, blue: token.b, opacity: token.a)
    }
}
