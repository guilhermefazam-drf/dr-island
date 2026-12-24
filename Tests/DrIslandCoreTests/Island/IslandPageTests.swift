import Testing

@testable import DrIslandCore

@Suite struct IslandPageTests {
    @Test func overviewComesBeforeManagement() {
        #expect(IslandPage.allCases == [.overview, .management])
        #expect(IslandPage(rawValue: 1) == .management)
        #expect(IslandPage(rawValue: 2) == nil)
    }

    @Test func titlesAreInPortuguese() {
        #expect(IslandPage.overview.title == "Resumo")
        #expect(IslandPage.management.title == "Gestão")
    }

    /// Both pages stay in the view tree, so the one out of sight has to pause what it animates.
    @Test func aPageIsOffScreenOnlyWhenTheOtherFillsTheIsland() {
        #expect(!IslandPage.overview.isOffScreen(progress: 0) && IslandPage.management.isOffScreen(progress: 0))
        #expect(IslandPage.overview.isOffScreen(progress: 1) && !IslandPage.management.isOffScreen(progress: 1))
        // Halfway through a swipe both show.
        #expect(!IslandPage.overview.isOffScreen(progress: 0.5) && !IslandPage.management.isOffScreen(progress: 0.5))
        // Pulling past the edges.
        #expect(!IslandPage.overview.isOffScreen(progress: -0.1) && IslandPage.management.isOffScreen(progress: -0.1))
        #expect(IslandPage.overview.isOffScreen(progress: 1.1) && !IslandPage.management.isOffScreen(progress: 1.1))
    }

    @Test func themesHaveTheirPortugueseTitle() {
        #expect(IslandTheme.allCases.map(\.title) == ["Clássico", "Neutro"])
    }
}
