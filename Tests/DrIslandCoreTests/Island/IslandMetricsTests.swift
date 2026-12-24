import Testing

@testable import DrIslandCore

@Suite struct IslandMetricsTests {
    @Test func regularValues() {
        let m = IslandMetrics.forDensity(.regular)
        #expect(m == .regular)
        #expect(m.cardPadding == 14); #expect(m.cardGap == 12); #expect(m.cardRadius == 18)
        #expect(m.rowHeight == 26); #expect(m.rowHasMeta); #expect(m.cardHeader == 26); #expect(m.tile == 24)
        #expect(m.titleSize == 13); #expect(m.bodySize == 13); #expect(m.metaSize == 11.5)
        #expect(m.ringSize == 84); #expect(m.dockIcon == 30)
    }

    @Test func compactValues() {
        let m = IslandMetrics.forDensity(.compact)
        #expect(m == .compact)
        #expect(m.cardPadding == 9); #expect(m.cardGap == 8); #expect(m.cardRadius == 12)
        #expect(m.rowHeight == 22); #expect(!m.rowHasMeta); #expect(m.cardHeader == 20); #expect(m.tile == 18)
        #expect(m.titleSize == 11.5); #expect(m.bodySize == 11.5); #expect(m.metaSize == 10.5)
        #expect(m.ringSize == 52); #expect(m.dockIcon == 22)
        #expect(m.listHeader == 16); #expect(m.listRule == 9); #expect(m.sectionSpacing == 8)
    }

    @Test func aRowFitsItsAvatarInEveryLook() {
        // The avatar is the row's tallest part: 4 pt smaller than the tile at Normal, 2 pt at Compacto.
        for theme in [IslandTheme.classico, .neutro] {
            let regular = IslandMetrics.forDensity(.regular, theme: theme), compact = IslandMetrics.forDensity(.compact, theme: theme)
            #expect(regular.rowHeight >= regular.tile - 4 + 2 && compact.rowHeight >= compact.tile - 2 + 2, "\(theme)")
        }
    }

    @Test func cardAddsPaddingOnBothSides() {
        #expect(IslandMetrics.regular.card(100) == 128)
        #expect(IslandMetrics.compact.card(100) == 118)
    }

    @Test func emptyListSectionTakesNoRoom() {
        #expect(IslandMetrics.regular.listSection(rows: 0) == 0)
        #expect(IslandMetrics.regular.listSection(rows: 3) == 20 + 2 + 3 * 26)
    }

    @Test func listCardWithOneUntitledList() {
        let m = IslandMetrics.regular
        #expect(m.listCard(rows: 0) == 28 + 26)
        #expect(m.listCard(rows: 4) == 28 + 26 + 4 * 26)
    }

    @Test func listCardWithNotesAroundTitledLists() {
        let m = IslandMetrics.forDensity(.regular)
        #expect(m.listCard(untitled: 1, sections: [2, 3]) == m.listCard(sections: [2, 3]) + 26)
        #expect(m.listCard(untitled: 2, sections: []) == m.listCard(rows: 2))
    }

    @Test func listCardWithTitledListsSkipsEmptyOnesAndRulesBetween() {
        let m = IslandMetrics.regular
        // Two non-empty lists: header, both sections and one rule.
        let two: Double = 22 + 2 * 26, three: Double = 22 + 3 * 26
        #expect(m.listCard(sections: [2, 3]) == 28 + 26 + two + three + 13)
        // An empty list adds neither a section nor a rule.
        #expect(m.listCard(sections: [2, 0]) == m.listCard(sections: [2]))
        #expect(m.listCard(sections: [0, 0]) == m.card(26))
    }

    @Test func compactNeverTallerThanToday() {
        let c = IslandMetrics.forDensity(.compact)
        for rows in 0...10 {
            let today = 20.0 + (rows == 0 ? 0 : 20 + 2 + Double(rows) * 25) + 20  // today's one-list card
            #expect(c.listCard(sections: [rows]) <= today, "\(rows) rows, titled")
            #expect(c.listCard(rows: rows) <= today, "\(rows) rows")
        }
    }

    @Test func densityFallsBackToNormal() {
        #expect(IslandDensity(stored: nil) == .regular)
        #expect(IslandDensity(stored: "xpto") == .regular)
        #expect(IslandDensity(stored: "compact") == .compact)
        #expect(IslandDensity.regular.title == "Normal")
        #expect(IslandDensity.compact.title == "Compacto")
    }
}

@Suite struct IslandThemeMetricsTests {
    @Test func theCalmLookIsTighterWithTheSameType() {
        for density in [IslandDensity.regular, .compact] {
            let base = IslandMetrics.forDensity(density)
            let calm = IslandMetrics.forDensity(density, theme: .neutro)
            #expect(calm.cardPadding < base.cardPadding && calm.rowHeight < base.rowHeight)
            #expect(calm.cardGap < base.cardGap && calm.sectionSpacing < base.sectionSpacing)
            #expect(calm.cardSidePadding < base.cardSidePadding && calm.columnGap < base.columnGap)
            #expect(calm.sideMargin < base.sideMargin)
            #expect(calm.bodySize == base.bodySize && calm.cardHeader == base.cardHeader)
            #expect(IslandMetrics.forDensity(density, theme: .classico) == base)
        }
    }
}
