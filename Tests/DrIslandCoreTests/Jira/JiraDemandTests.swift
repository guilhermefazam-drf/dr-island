import Testing

@testable import DrIslandCore

@Suite struct JiraDemandTests {
    private let allJiraHidden: Set<IslandBlock> = [.jira, .sprint, .backlog, .pullRequests]

    @Test func notNeededWhenEverythingThatUsesItIsHiddenAndAlertsAreOff() {
        #expect(!JiraDemand.isNeeded(alerts: false, style: .camadas, hidden: allJiraHidden))
    }

    @Test func jiraAlertsKeepItReading() {
        #expect(JiraDemand.isNeeded(alerts: true, style: .camadas, hidden: allJiraHidden))
    }

    @Test func bentoNumbersKeepItReading() {
        #expect(JiraDemand.isNeeded(alerts: false, style: .bento, hidden: allJiraHidden))
    }

    @Test func anyVisibleJiraCardKeepsItReading() {
        for shown in [IslandBlock.jira, .sprint, .backlog] {
            #expect(JiraDemand.isNeeded(alerts: false, style: .camadas, hidden: allJiraHidden.subtracting([shown])), "\(shown)")
        }
    }

    @Test func visiblePullRequestsKeepItReadingForTheApprovalBar() {
        #expect(JiraDemand.isNeeded(alerts: false, style: .camadas, hidden: allJiraHidden.subtracting([.pullRequests])))
    }

    @Test func otherBlocksDoNotMatter() {
        #expect(!JiraDemand.isNeeded(alerts: false, style: .camadas, hidden: allJiraHidden.union([.claude, .music])))
    }
}
