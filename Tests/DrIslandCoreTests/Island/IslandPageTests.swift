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

    @Test func themesHaveTheirPortugueseTitle() {
        #expect(IslandTheme.allCases.map(\.title) == ["Calma", "Grafite", "Meia-noite", "Aurora", "Claro"])
    }
}
