import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PullRequestSpokenTests {
    private func pr(
        ci: CIState = .passing, review: ReviewState = .reviewRequired, conflicts: Bool = false, draft: Bool = false,
        role: PullRequest.Role = .authored, author: String? = nil, threads: Int? = nil, tally: ApprovalTally? = nil
    ) -> PullRequest {
        PullRequest(
            number: 1482, title: "APP-512 Simulador", url: URL(string: "https://github.com/exemplo/app-web/pull/1482")!,
            repository: "exemplo", isDraft: draft, ci: ci, review: review, hasConflicts: conflicts, role: role, author: author,
            unresolvedThreadCount: threads, approvalTally: tally)
    }

    @Test func saysWhatTheIconsOfTheRowShow() {
        let tally = ApprovalTally(humans: 1, codeRabbit: false, decision: .reviewRequired)
        #expect(
            pr(ci: .failing, conflicts: true, threads: 2, tally: tally).spoken(change: nil)
                == "PR 1482, APP-512 Simulador, app-web, CI falhou, CodeRabbit ainda não aprovou, Aguarda review, "
                + "aprovações: 1 de 1, conflitos com a branch base, 2 threads por resolver")
    }

    @Test func startsWithTheUnseenChangeAndNamesTheAuthor() {
        let change = PRChange(prID: "x", ref: "#1482", title: "APP-512 Simulador", kind: .reviewRequested)
        #expect(
            pr(role: .reviewRequested, author: "Ana Nunes").spoken(change: change)
                == "novo review, PR 1482, APP-512 Simulador, app-web, de Ana Nunes, CI a passar, CodeRabbit ainda não aprovou, Aguarda review"
        )
    }

    @Test func aDraftSaysSoAndLeavesOutTheApprovals() {
        let tally = ApprovalTally(humans: 0, codeRabbit: false, decision: .none)
        let text = pr(ci: .none, review: .none, draft: true, tally: tally).spoken(change: nil)
        #expect(text == "PR 1482, APP-512 Simulador, app-web, rascunho, Sem CI")
    }

    @Test func codeRabbitCommentsAreCounted() {
        let tally = ApprovalTally(
            humans: 0, codeRabbit: false, decision: .reviewRequired, codeRabbitRejected: true, codeRabbitOpenThreads: 1)
        #expect(pr(tally: tally).codeRabbitText == "CodeRabbit pediu alterações · 1 comentário do CodeRabbit por resolver")
        #expect(pr(tally: ApprovalTally(humans: 0, codeRabbit: true, decision: .none)).codeRabbitText == "CodeRabbit aprovou")
    }

    @Test func theUsersOwnApprovalIsNotThePRs() {
        let mine = PullRequest(
            number: 1, title: "x", url: URL(string: "https://github.com/a/b/pull/1")!, repository: "a/b", isDraft: false, ci: .passing,
            review: .approved, hasConflicts: false, role: .reviewRequested, teamReview: .reviewRequired)
        #expect(mine.reviewText == "Aprovaste; faltam aprovações")
    }
}
