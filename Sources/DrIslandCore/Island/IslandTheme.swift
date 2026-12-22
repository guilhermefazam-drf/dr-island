import Foundation

/// The island's colour themes. Clássico (the original colours) is the default; Neutro is grey with one accent,
/// green/amber/red only where they mean something. The raw values are the names first stored ("calma", "grafite"), so
/// a saved choice survives the rename; any other stored value (the removed Meia-noite, Aurora and Claro) falls back
/// to Clássico.
public enum IslandTheme: String, CaseIterable, Codable, Sendable {
    case classico = "grafite"
    case neutro = "calma"

    /// The stored setting (or a `DR_ISLAND_THEME` value, which may also use the new names), or Clássico when it is
    /// missing or unknown.
    public init(stored: String?) {
        switch stored {
        case "neutro": self = .neutro
        case "classico", "clássico": self = .classico
        default: self = stored.flatMap(IslandTheme.init(rawValue:)) ?? .classico
        }
    }

    public var title: String {
        switch self {
        case .classico: "Clássico"
        case .neutro: "Neutro"
        }
    }

    public var palette: IslandPalette {
        switch self {
        case .neutro:
            IslandPalette(
                base: [ThemeColor(0x000000)], collar: ThemeColor(0x000000),
                surface: ThemeColor(0xFFFFFF, alpha: 0.045), surfaceRaised: ThemeColor(0xFFFFFF, alpha: 0.075),
                border: ThemeColor(0xFFFFFF, alpha: 0.06), highlight: ThemeColor(0xFFFFFF, alpha: 0.04),
                text: ThemeColor(0xF2F2F3), textSecondary: ThemeColor(0x9A9AA0), textTertiary: ThemeColor(0x76767D),
                accent: ThemeColor(0x7AAFE0), green: ThemeColor(0x6FB886), amber: ThemeColor(0xD6AE62), red: ThemeColor(0xE0716A),
                purple: ThemeColor(0x8E8E8E), pink: ThemeColor(0x8E8E8E), orange: ThemeColor(0x8E8E8E), info: ThemeColor(0x8E8E8E),
                neutral: ThemeColor(0x8E8E8E), isLight: false, quietChrome: true)
        case .classico:
            IslandPalette(
                base: [ThemeColor(0x000000)], collar: ThemeColor(0x000000),
                surface: ThemeColor(0xFFFFFF, alpha: 0.055), surfaceRaised: ThemeColor(0xFFFFFF, alpha: 0.09),
                border: ThemeColor(0xFFFFFF, alpha: 0.07), highlight: ThemeColor(0xFFFFFF, alpha: 0.06),
                text: ThemeColor(0xF3F3F5), textSecondary: ThemeColor(0xA1A1AA), textTertiary: ThemeColor(0x6C6C75),
                accent: ThemeColor(0x00A6E5), green: ThemeColor(0x28C840), amber: ThemeColor(0xFEBC2E), red: ThemeColor(0xFF5F57),
                purple: ThemeColor(0xBF8BFF), pink: ThemeColor(0xFF6B9A), orange: ThemeColor(0xFF9F5A), info: ThemeColor(0x5C9EFF),
                neutral: ThemeColor(0x8E8E93), isLight: false)
        }
    }
}
