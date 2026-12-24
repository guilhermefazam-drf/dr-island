import Testing

@testable import DrIslandCore

@Suite struct ApprovalTallyTests {
    @Test func aRequestedChangeAlwaysWins() {
        let tally = ApprovalTally(humans: 3, codeRabbit: true, decision: .changesRequested)
        #expect(tally.review(required: 1) == .changesRequested)
    }

    @Test func approvedNeedsCodeRabbitAndEnoughPeople() {
        #expect(ApprovalTally(humans: 1, codeRabbit: true, decision: .reviewRequired).review(required: 1) == .approved)
        #expect(ApprovalTally(humans: 1, codeRabbit: true, decision: .approved).review(required: 2) == .reviewRequired)
        #expect(ApprovalTally(humans: 2, codeRabbit: false, decision: .approved).review(required: 1) == .reviewRequired)
    }

    @Test func shortOfApprovalGitHubsOwnDecisionStands() {
        #expect(ApprovalTally(humans: 0, codeRabbit: false, decision: .none).review(required: 1) == ReviewState.none)
        #expect(ApprovalTally(humans: 0, codeRabbit: true, decision: .reviewRequired).review(required: 1) == .reviewRequired)
    }

    @Test func codeRabbitIsFlaggedByARejectionOrOpenThreads() {
        #expect(!ApprovalTally(humans: 0, codeRabbit: false, decision: .none).codeRabbitFlagged)
        #expect(ApprovalTally(humans: 0, codeRabbit: false, decision: .none, codeRabbitRejected: true).codeRabbitFlagged)
        #expect(ApprovalTally(humans: 0, codeRabbit: false, decision: .none, codeRabbitOpenThreads: 2).codeRabbitFlagged)
    }

    @Test func codeRabbitIsRecognisedByItsLogin() {
        #expect(ApprovalRule.isCodeRabbit("coderabbitai"))
        #expect(ApprovalRule.isCodeRabbit("CodeRabbitAI[bot]"))
        #expect(!ApprovalRule.isCodeRabbit("rabbit"))
    }

    @Test func secondReviewQueryAsksForTheLabel() {
        #expect(ApprovalRule.secondReviewJQL == #"labels = "2nd_review" ORDER BY updated DESC"#)
        #expect(ApprovalRule.defaultHumans == 1 && ApprovalRule.secondReviewHumans == 2)
    }
}
