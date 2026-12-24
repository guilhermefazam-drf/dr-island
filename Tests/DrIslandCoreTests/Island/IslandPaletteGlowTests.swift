import Testing

@testable import DrIslandCore

@Suite struct IslandPaletteGlowTests {
    @Test(arguments: IslandTheme.allCases) func theGradientRunsFromEndToEnd(_ theme: IslandTheme) {
        let palette = theme.palette
        #expect(palette.glow(at: 0) == palette.glow.first)
        #expect(palette.glow(at: 0.5) == palette.glow[1])
        #expect(palette.glow(at: 1) == palette.glow.last)
        #expect(palette.glow(at: 7) == palette.glow.last)
    }

    /// The usage drawn over it must not be mistaken for the base.
    @Test(arguments: IslandTheme.allCases) func noStateColourIsInIt(_ theme: IslandTheme) {
        let palette = theme.palette
        for state in [palette.green, palette.amber, palette.red] { #expect(!palette.glow.contains(state)) }
    }
}
