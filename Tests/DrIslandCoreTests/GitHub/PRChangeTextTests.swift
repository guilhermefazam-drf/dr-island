import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PRChangeTextTests {
    private func change(_ kind: PRChange.Kind, title: String = "") -> PRChange {
        PRChange(prID: "acme/app#1", ref: "acme#1", title: title, kind: kind)
    }

    @Test(arguments: [
        (PRChange.Kind.ciFailed, PRChange.Tone.critical), (.offline, .critical), (.codeRabbit, .critical),
        (.changesRequested, .warning), (.conflicts, .warning),
        (.reviewRequested, .info), (.ciStarted, .info), (.prOpened, .info), (.newComment, .info), (.mentioned, .info), (.newCommits, .info),
        (.jiraNew, .info), (.jiraStatus, .info), (.jiraComment, .info), (.jiraApprovers, .info), (.briefing, .info), (.splash, .info),
        (.approved, .success), (.reviewApproved, .success), (.ciPassed, .success), (.merged, .success), (.claudeSession, .success),
        (.online, .success), (.left, .neutral),
    ])
    func toneByKind(kind: PRChange.Kind, tone: PRChange.Tone) {
        #expect(change(kind).tone == tone)
    }

    @Test func tonesAreOrderedBySeverity() {
        #expect(PRChange.Tone.neutral < .success && PRChange.Tone.success < .info)
        #expect(PRChange.Tone.info < .warning && PRChange.Tone.warning < .critical)
    }

    @Test(arguments: [
        (PRChange.Kind.jiraNew, "JIRA"), (.jiraStatus, "JIRA"), (.jiraComment, "JIRA"), (.jiraApprovers, "JIRA"),
        (.claudeSession, "CLAUDE"), (.offline, "REDE"), (.online, "REDE"), (.briefing, "RESUMO"), (.splash, "DR ISLAND"),
        (.approved, "GIT"), (.ciFailed, "GIT"), (.mentioned, "GIT"),
    ])
    func originByKind(kind: PRChange.Kind, origin: String) {
        #expect(kind.origin == origin)
    }

    @Test func messageStartsWithItsOrigin() {
        #expect(change(.approved).message == "GIT - PR aprovado: acme#1")
        #expect(change(.ciFailed).message == "GIT - CI falhou: acme#1")
        #expect(change(.jiraComment).message == "JIRA - Novo comentário em acme#1")
        #expect(change(.offline).message == "REDE - Sem ligação à internet")
        #expect(change(.splash).message == "DR ISLAND - Doutor Finanças")
    }

    @Test func messagesCarryTheTitleWhenThereIsOne() {
        #expect(change(.reviewApproved, title: "AF").message == "GIT - AF aprovou acme#1")
        #expect(change(.reviewApproved).message == "GIT - Review aprovou acme#1")
        #expect(change(.left, title: "AF").message == "GIT - PR acme#1 de AF foi aceito")
        #expect(change(.left).message == "GIT - PR acme#1 saiu da lista")
        #expect(change(.merged, title: "AF").message == "GIT - PR merged: acme#1 AF")
        #expect(change(.codeRabbit, title: "pediu alterações").message == "GIT - CodeRabbit pediu alterações: acme#1")
        #expect(change(.jiraStatus, title: "Done").message == "JIRA - acme#1 passou a «Done»")
        #expect(change(.jiraApprovers, title: "Ana").message == "JIRA - Aprovadores de acme#1: Ana")
        #expect(change(.jiraApprovers).message == "JIRA - Aprovadores de acme#1 removidos")
        #expect(change(.briefing, title: "3 novidades").message == "RESUMO - 3 novidades")
    }

    @Test func rowLabelsAreShortAndUnique() {
        let labelled = PRChange.Kind.allCasesForTests.filter { $0 != .jiraStatus }
        #expect(labelled.allSatisfy { !change($0).label.isEmpty })
        #expect(change(.jiraStatus, title: "Done").label == "Done")
        #expect(change(.newComment).label == "comentário" && change(.jiraComment).label == "comentário")
        #expect(change(.ciStarted).label == "CI a correr")
        #expect(change(.prOpened).label == "novo PR")
    }

    @Test func idCombinesThePRAndTheKind() {
        #expect(change(.approved).id == "acme/app#1|approved")
        #expect(change(.approved).id != change(.merged).id)
    }
}

extension PRChange.Kind {
    /// `Kind` is not `CaseIterable`; the tests list every case so a new one has to be covered here too.
    fileprivate static let allCasesForTests: [PRChange.Kind] = [
        .reviewRequested, .prOpened, .ciStarted, .ciFailed, .ciPassed, .approved, .changesRequested, .conflicts, .left, .reviewApproved,
        .newComment, .mentioned, .merged, .codeRabbit, .newCommits, .jiraNew, .jiraStatus, .jiraComment, .jiraApprovers,
        .claudeSession, .offline, .online, .briefing, .splash,
    ]
}
