import Foundation
import Testing

@testable import DrIslandCore

@Suite struct LinkedPullRequestStateTests {
    @Test func theWorstStateWinsByOrder() {
        #expect(LinkedPullRequests.State.ciFailed < .changesRequested)
        #expect(LinkedPullRequests.State.changesRequested < .ciRunning)
        #expect(LinkedPullRequests.State.ciRunning < .waiting)
        #expect(LinkedPullRequests.State.waiting < .approved)
        #expect([LinkedPullRequests.State.approved, .ciFailed, .waiting].min() == .ciFailed)
    }

    @Test func everyStateHasADistinctLabel() {
        let states: [LinkedPullRequests.State] = [.ciFailed, .changesRequested, .ciRunning, .waiting, .approved]
        #expect(Set(states.map(\.label)).count == states.count)
        #expect(LinkedPullRequests.State.ciFailed.label == "CI falhou")
        #expect(LinkedPullRequests.State.approved.label == "aprovado, falta merge")
    }
}
