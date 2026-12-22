import Foundation

extension IslandPalette {
    /// Colours for island pieces drawn inside the Settings window when macOS is in light mode (the settings follow the
    /// system appearance, not the island's theme). The island itself has no light theme.
    public static let settingsLight = IslandPalette(
        base: [ThemeColor(0xF2F3F6)], collar: ThemeColor(0x000000),
        surface: ThemeColor(0xFFFFFF), surfaceRaised: ThemeColor(0xF0F2F5),
        border: ThemeColor(0x0F141E, alpha: 0.08), highlight: ThemeColor(0xFFFFFF),
        text: ThemeColor(0x15171C), textSecondary: ThemeColor(0x5B616D), textTertiary: ThemeColor(0x8D939E),
        accent: ThemeColor(0x0088C2), green: ThemeColor(0x1F9D46), amber: ThemeColor(0xB7791F), red: ThemeColor(0xD6322B),
        purple: ThemeColor(0x7C4DD6), pink: ThemeColor(0xD63D74), orange: ThemeColor(0xD0661F), info: ThemeColor(0x2F6FDB),
        neutral: ThemeColor(0x80868F), isLight: true)
}
