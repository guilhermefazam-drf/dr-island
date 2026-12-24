import Testing

@testable import DrIslandCore

@Suite struct IslandTextScaleTests {
    private static let percents = Array(stride(from: IslandTextScale.range.lowerBound, through: IslandTextScale.range.upperBound, by: 5))

    @Test func aStoredPercentageStaysInRange() {
        #expect(IslandTextScale.factor(percent: 100) == 1 && IslandTextScale.factor(percent: 125) == 1.25)
        #expect(IslandTextScale.factor(percent: 10) == 1 && IslandTextScale.factor(percent: 900) == 1.4)
        #expect(IslandTextScale.factor(percent: .nan) == 1)
    }

    @Test func theDesignsSizeChangesNothing() {
        let m = IslandMetrics.forDensity(.regular, theme: .neutro)
        #expect(m.scaled(by: 1) == m)
        #expect(m.type(9) == 9 && m.room(14) == 14)
    }

    @Test func textAndItsRoomGrowTogetherAndSpacingStays() {
        let m = IslandMetrics.forDensity(.regular, theme: .neutro), big = m.scaled(by: 1.25)
        #expect(big.bodySize == 16.25 && big.rowHeight == 30 && big.tile == 30)
        #expect(big.type(8) == 10 && big.room(14) == 18)
        #expect(big.cardPadding == m.cardPadding && big.cardGap == m.cardGap && big.sideMargin == m.sideMargin)
    }

    @Test(arguments: percents) func aRowFitsItsTextAndAvatarAtEverySize(percent: Double) {
        for theme in [IslandTheme.classico, .neutro] {
            for density in IslandDensity.allCases {
                let m = IslandMetrics.forDensity(density, theme: theme).scaled(by: IslandTextScale.factor(percent: percent))
                #expect(m.rowHeight >= m.bodySize * 1.25, "\(theme) \(density)")
                #expect(m.rowHeight >= m.tile - (m.rowHasMeta ? 4 : 2), "\(theme) \(density)")
            }
        }
    }

    @Test func theIslandWidensWithTheTextUpToTheScreen() {
        let layout = IslandLayoutConfig.threeColumns
        func width(_ scale: Double, _ screen: Double) -> Double {
            layout.width(density: .regular, style: .bento, textScale: scale, available: screen)
        }
        #expect(width(1, 1400) == 960 && width(1.2, 1400) == 1152)
        #expect(width(1.4, 3000) == 1344)
        #expect(width(1.4, 1200) == 1200)
        #expect(width(1.4, 800) == 960)  // never narrower than at 100 %
    }
}
