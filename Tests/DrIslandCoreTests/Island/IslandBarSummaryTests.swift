import Foundation
import Testing

@testable import DrIslandCore

@Suite struct IslandBarSummaryTests {
    @Test func orderIsClaudePRsJiraThenFocusOrMusic() {
        let parts = IslandBarSummary.parts(
            claudeFraction: 0.42, prCount: 3, prAttention: .critical, jira: (5, 2), focusRemaining: nil, nowPlaying: "A – B")
        #expect(
            parts == [
                .claude(percent: 42), .pullRequests(count: 3, attention: .critical), .jira(tasks: 5, approvals: 2), .music(title: "A – B"),
            ])
    }
    @Test func emptyPartsAreLeftOut() {
        #expect(
            IslandBarSummary.parts(claudeFraction: nil, prCount: 0, prAttention: .none, jira: nil, focusRemaining: nil, nowPlaying: nil)
                .isEmpty)
        #expect(
            IslandBarSummary.parts(claudeFraction: nil, prCount: 0, prAttention: .none, jira: (0, 0), focusRemaining: nil, nowPlaying: nil)
                .isEmpty)
    }
    @Test func runningFocusWinsOverMusic() {
        #expect(
            IslandBarSummary.parts(claudeFraction: nil, prCount: 0, prAttention: .none, jira: nil, focusRemaining: 600, nowPlaying: "X")
                == [.focus(remaining: 600)])
    }
    @Test func percentIsRoundedAndClamped() {
        #expect(
            IslandBarSummary.parts(claudeFraction: 1.3, prCount: 0, prAttention: .none, jira: nil, focusRemaining: nil, nowPlaying: nil)
                == [.claude(percent: 100)])
    }
}
