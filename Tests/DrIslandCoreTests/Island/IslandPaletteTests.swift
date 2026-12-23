import Foundation
import Testing

@testable import DrIslandCore

@Suite struct IslandPaletteTests {
    @Test func everyBlockHasASourceColourFromThePalette() {
        let p = IslandTheme.classico.palette
        #expect(p.source(.claude) == p.orange)
        #expect(p.source(.pullRequests) == p.purple)
        #expect(p.source(.jira) == p.accent)
        #expect(p.source(.focus) == p.green)
        #expect(p.source(.music) == p.pink)
        #expect(p.source(.alerts) == p.amber)
    }

    @Test func noAccessibilitySettingLeavesThePaletteAlone() {
        for theme in IslandTheme.allCases {
            #expect(theme.palette.adjusted(increaseContrast: false, reduceTransparency: false) == theme.palette)
        }
    }

    @Test func reduceTransparencyMakesTheSurfacesOpaque() {
        for theme in IslandTheme.allCases {
            let p = theme.palette
            let a = p.adjusted(increaseContrast: false, reduceTransparency: true)
            #expect(a.surface.a == 1, "\(theme)")
            #expect(a.surfaceRaised.a == 1, "\(theme)")
            #expect(a.surface == p.surface.over(p.base.last!), "\(theme)")
            #expect(a.text == p.text && a.border == p.border, "\(theme)")
        }
    }

    @Test func increaseContrastStrengthensBordersAndSecondaryText() {
        for theme in IslandTheme.allCases {
            let p = theme.palette
            let a = p.adjusted(increaseContrast: true, reduceTransparency: false)
            #expect(a.border.a >= p.border.a, "\(theme)")
            #expect(a.border.a <= 1, "\(theme)")
            #expect(a.textTertiary.contrast(with: a.text) <= p.textTertiary.contrast(with: p.text), "\(theme)")
            #expect(a.surface.a >= p.surface.a, "\(theme)")
        }
    }

    @Test func quietSourcesAreGrey() {
        let p = IslandTheme.neutro.palette
        for block in IslandBlock.allCases {
            #expect(p.source(block) == p.textSecondary, "\(block)")
        }
    }

    @Test func adjustedKeepsQuietChrome() {
        #expect(IslandTheme.neutro.palette.adjusted(increaseContrast: true, reduceTransparency: true).quietChrome)
    }

    @Test func tileFillIsQuietOnlyInCalma() {
        let calma = IslandTheme.neutro.palette
        #expect(calma.tileFill(for: .music) == calma.surfaceRaised)
        let grafite = IslandTheme.classico.palette
        #expect(grafite.tileFill(for: .music) == grafite.pink.withAlpha(0.2))
    }

    /// WCAG AA for small text: keys, PR numbers and chart axes, on every card they are drawn on.
    @Test func tertiaryTextIsReadableOnCards() {
        for theme in IslandTheme.allCases {
            let p = theme.palette
            let base = p.base.last!
            let card = p.surface.over(base)
            for background in [base, card, p.surfaceRaised.over(card), p.accent.withAlpha(0.14).over(base)] {
                #expect(p.textTertiary.contrast(with: background) >= 4.5, "\(theme)")
            }
            #expect(p.textTertiary.luminance < p.textSecondary.luminance, "\(theme)")
        }
    }

    @Test func rowKeysAreReadableOnTintedRows() {
        let p = IslandTheme.classico.palette
        let base = p.base.last!
        for card in [p.surface.over(base), p.accent.withAlpha(0.14).over(base)] {
            for tone in [p.amber, p.red, p.green, p.info, p.neutral] {
                #expect(p.rowKey(tinted: true).contrast(with: tone.withAlpha(0.16).over(card)) >= 4.5)
            }
        }
        #expect(p.rowKey(tinted: false) == p.textTertiary)
    }
}
