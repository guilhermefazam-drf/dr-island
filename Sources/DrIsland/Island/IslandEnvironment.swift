import DrIslandCore
import SwiftUI

private struct IslandPaletteKey: EnvironmentKey { static let defaultValue = IslandTheme.classico.palette }
private struct IslandMetricsKey: EnvironmentKey { static let defaultValue = IslandMetrics.forDensity(.regular) }
private struct IslandContentHiddenKey: EnvironmentKey { static let defaultValue = false }
private struct IslandAnchorKey: EnvironmentKey { static let defaultValue = IslandAnchor.top }

/// The screen edge the island hangs from. At the bottom the whole island is drawn mirrored (so everything grows
/// upwards with the same code), and the pieces with text are turned upright again with `islandUpright()`.
enum IslandAnchor { case top, bottom, side }

extension EnvironmentValues {
    /// The colour tokens of the island's theme; island views use these instead of literal colours.
    var islandPalette: IslandPalette {
        get { self[IslandPaletteKey.self] }
        set { self[IslandPaletteKey.self] = newValue }
    }

    var islandAnchor: IslandAnchor {
        get { self[IslandAnchorKey.self] }
        set { self[IslandAnchorKey.self] = newValue }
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

private struct IslandUpright: ViewModifier {
    @Environment(\.islandAnchor) private var anchor
    func body(content: Content) -> some View {
        content.scaleEffect(x: 1, y: anchor == .bottom ? -1 : 1)
    }
}

extension View {
    /// Undoes the island's mirror at the bottom of the screen, so text and pictures read the right way up.
    func islandUpright() -> some View { modifier(IslandUpright()) }
}
