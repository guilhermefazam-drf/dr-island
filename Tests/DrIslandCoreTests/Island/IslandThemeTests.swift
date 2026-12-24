import Testing

@testable import DrIslandCore

@Suite struct IslandThemeTests {
    @Test func classicoIsTheDefault() {
        #expect(IslandTheme(stored: nil) == .classico)
        #expect(IslandTheme(stored: "xpto") == .classico)
    }

    @Test func removedThemesFallBackToClassico() {
        for old in ["meia-noite", "aurora", "claro"] {
            #expect(IslandTheme(stored: old) == .classico, "\(old)")
        }
    }

    @Test func savedChoicesSurviveTheRename() {
        #expect(IslandTheme(stored: "calma") == .neutro)
        #expect(IslandTheme(stored: "grafite") == .classico)
        #expect(IslandTheme.neutro.rawValue == "calma")
        #expect(IslandTheme.classico.rawValue == "grafite")
    }

    @Test func newNamesAreAcceptedToo() {
        #expect(IslandTheme(stored: "neutro") == .neutro)
        #expect(IslandTheme(stored: "classico") == .classico)
    }

    @Test func titles() {
        #expect(IslandTheme.allCases.map(\.title) == ["Clássico", "Neutro"])
    }

    @Test func onlyCalmaIsQuiet() {
        #expect(IslandTheme.allCases.filter { $0.palette.quietChrome } == [.neutro])
    }

    @Test func calmaKeepsTheMeaningfulHues() {
        let p = IslandTheme.neutro.palette
        // Muted, so the meaning shows without the island turning colourful again.
        #expect(p.accent == .calmBlue)
        #expect(p.red == ThemeColor(0xE0716A))
        #expect(p.green == ThemeColor(0x6FB886))
        #expect(p.amber == ThemeColor(0xD6AE62))
        for c in [p.purple, p.pink, p.orange, p.info, p.neutral] {
            #expect(c.r == c.g && c.g == c.b, "\(c)")
        }
        #expect(p.isLight == false)
    }

    @Test func noThemeIsLight() {
        #expect(IslandTheme.allCases.allSatisfy { !$0.palette.isLight })
        #expect(IslandPalette.settingsLight.isLight)
    }

    @Test func everyBlueComesFromTheBrandBlue() {
        #expect(ThemeColor.brandBlue == ThemeColor(0x0099CC))
        #expect(IslandTheme.classico.palette.accent == .brandBlue)
        // Readable as text on the black island, in both themes.
        for blue in [ThemeColor.brandBlue, .calmBlue] {
            #expect(blue.contrast(with: ThemeColor(0x000000)) > 4.5)
        }
    }

    @Test func contrastIsTheWCAGRatio() {
        #expect(abs(ThemeColor(0x000000).contrast(with: ThemeColor(0xFFFFFF)) - 21) < 0.01)
        #expect(ThemeColor(0x777777).contrast(with: ThemeColor(0x777777)) == 1)
    }

    @Test func grafiteInfoAndNeutralTokens() {
        let p = IslandTheme.classico.palette
        #expect(p.info == .brandBlue)
        #expect(p.neutral == ThemeColor(0x8E8E93))
    }

    @Test func increasedContrastRaisesSecondaryText() {
        for theme in IslandTheme.allCases {
            let p = theme.palette
            let a = p.adjusted(increaseContrast: true, reduceTransparency: false)
            let card = p.surface.over(p.base.last!)
            let adjustedCard = a.surface.over(a.base.last!)
            #expect(a.textSecondary.contrast(with: adjustedCard) > p.textSecondary.contrast(with: card), "\(theme)")
            #expect(a.border.a >= p.border.a, "\(theme)")
        }
    }

    @Test func reducedTransparencyMakesSurfacesOpaque() {
        for theme in IslandTheme.allCases {
            let p = theme.palette
            let a = p.adjusted(increaseContrast: false, reduceTransparency: true)
            #expect(a.surface.a == 1, "\(theme)")
            #expect(a.surfaceRaised.a == 1, "\(theme)")
            #expect(a.surface == p.surface.over(p.base.last!), "\(theme)")
        }
    }

    @Test func noSettingsLeavesThePaletteUnchanged() {
        for theme in IslandTheme.allCases {
            #expect(theme.palette.adjusted(increaseContrast: false, reduceTransparency: false) == theme.palette)
        }
    }

    @Test func mixedAndWithAlpha() {
        let black = ThemeColor(0x000000), white = ThemeColor(0xFFFFFF)
        #expect(black.mixed(with: white, amount: 0) == black)
        #expect(black.mixed(with: white, amount: 1) == white)
        #expect(black.mixed(with: white, amount: 0.5).r == 0.5)
        #expect(black.mixed(with: white, amount: 2) == white)
        #expect(white.withAlpha(0.3).a == 0.3)
        #expect(white.withAlpha(1.5).a == 1)
    }
}
