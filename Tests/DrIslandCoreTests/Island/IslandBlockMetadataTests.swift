import Foundation
import Testing

@testable import DrIslandCore

@Suite struct IslandBlockMetadataTests {
    @Test func everyBlockHasAUniqueTitleAndIcon() {
        let blocks = IslandBlock.allCases
        #expect(blocks.allSatisfy { !$0.title.isEmpty && !$0.icon.isEmpty })
        #expect(Set(blocks.map(\.title)).count == blocks.count)
        #expect(Set(blocks.map(\.icon)).count == blocks.count)
    }

    @Test func everyKPIHasATitleIconAndABlock() {
        let kpis = BentoLayout.KPI.allCases
        #expect(kpis.allSatisfy { !$0.title.isEmpty && !$0.icon.isEmpty })
        #expect(Set(kpis.map(\.title)).count == kpis.count)
        #expect(Set(kpis.map(\.block)).count == kpis.count)
    }

    @Test func kpiBlocksMatchTheirSources() {
        #expect(BentoLayout.KPI.claude.block == .claude)
        #expect(BentoLayout.KPI.pullRequests.block == .pullRequests)
        #expect(BentoLayout.KPI.alerts.block == .alerts)
    }

    @Test func stylesHaveTitles() {
        #expect(IslandStyle.camadas.title == "Camadas")
        #expect(IslandStyle.bento.title == "Bento")
    }

    @Test func blocksSurviveACodableRoundTrip() throws {
        let data = try JSONEncoder().encode(IslandBlock.allCases)
        #expect(try JSONDecoder().decode([IslandBlock].self, from: data) == IslandBlock.allCases)
    }
}
