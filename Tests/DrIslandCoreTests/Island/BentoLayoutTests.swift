import Testing

@testable import DrIslandCore

@Suite struct BentoLayoutTests {
    private let all = Set(BentoLayout.KPI.allCases)

    @Test func styleFallsBackToCamadas() {
        #expect(IslandStyle(stored: nil) == .camadas)
        #expect(IslandStyle(stored: "xpto") == .camadas)
        #expect(IslandStyle(stored: "bento") == .bento)
    }

    @Test func bentoWidths() {
        #expect(IslandLayoutConfig.width(columns: 1, style: .bento) == 400)
        #expect(IslandLayoutConfig.width(columns: 2, style: .bento) == 780)
        #expect(IslandLayoutConfig.width(columns: 3, style: .bento) == 960)
        #expect(IslandLayoutConfig.width(columns: 1, density: .compact, style: .bento) == 340)
        #expect(IslandLayoutConfig.width(columns: 2, density: .compact, style: .bento) == 620)
        #expect(IslandLayoutConfig.width(columns: 3, density: .compact, style: .bento) == 800)
        #expect(IslandLayoutConfig.width(columns: 2, style: .camadas) == 660)
        #expect(IslandLayoutConfig.maxWidth >= 960)
    }

    @Test func kpisPerColumnCount() {
        #expect(BentoLayout.kpis(columns: 1, available: all) == [.claude, .pullRequests, .sprint, .focus])
        #expect(BentoLayout.kpis(columns: 2, available: all) == [.claude, .pullRequests, .sprint, .focus])
        #expect(BentoLayout.kpis(columns: 3, available: all) == [.claude, .pullRequests, .sprint, .focus, .jira, .alerts])
        #expect(BentoLayout.kpis(columns: 2, available: [.claude, .focus]) == [.claude, .focus])
    }

    @Test func kpiRows() {
        #expect(BentoLayout.kpiRows(count: 4, columns: 1) == 2)
        #expect(BentoLayout.kpiRows(count: 4, columns: 2) == 1)
        #expect(BentoLayout.kpiRows(count: 3, columns: 1) == 2)
        #expect(BentoLayout.kpiRows(count: 6, columns: 3) == 1)
        #expect(BentoLayout.kpiRows(count: 0, columns: 2) == 0)
    }

    @Test func listsKeepTheUsersColumnsMinusBlocksShownElsewhere() {
        // twoColumns: [briefing, claude, focus, music, history, alerts] | [pullRequests, sprint, backlog, jira, timeline]
        #expect(BentoLayout.listColumns(.twoColumns) == [[.briefing, .history], [.pullRequests, .sprint, .backlog, .jira, .timeline]])
        // With three columns the alerts are a column card again, in the column the user put them.
        #expect(
            BentoLayout.listColumns(.threeColumns) == [
                [.briefing, .history], [.pullRequests, .sprint, .backlog, .jira], [.timeline, .alerts],
            ])
    }

    @Test func numbersFollowTheUsersOrder() {
        let all = Set(BentoLayout.KPI.allCases)
        let order: [BentoLayout.KPI] = [.jira, .focus, .alerts, .claude, .sprint, .pullRequests]
        #expect(BentoLayout.kpis(columns: 3, available: all, order: order) == order)
        #expect(BentoLayout.kpis(columns: 2, available: all, order: order) == [.focus, .claude, .sprint, .pullRequests])
        #expect(BentoLayout.kpis(columns: 2, available: [.sprint, .focus], order: order) == [.focus, .sprint])
    }

    @Test func reorderingASubsetLeavesHiddenNumbersInPlace() {
        let order: [BentoLayout.KPI] = [.claude, .jira, .pullRequests, .sprint, .alerts, .focus]
        let subset: [BentoLayout.KPI] = [.claude, .pullRequests, .sprint, .focus]  // two columns
        // Focus to the front: Jira and alerts keep their slots (1 and 4).
        #expect(
            BentoLayout.reordering(order, subset: subset, moving: .focus, to: 0) == [
                .focus, .jira, .claude, .pullRequests, .alerts, .sprint,
            ])
        #expect(
            BentoLayout.reordering(order, subset: subset, moving: .claude, to: 99) == [
                .pullRequests, .jira, .sprint, .focus, .alerts, .claude,
            ])
        #expect(BentoLayout.reordering(order, subset: subset, moving: .jira, to: 0) == order)  // not in the subset
    }
}
