import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PullRequestChangesTests {
    @Test func messagesStartWithTheirOrigin() {
        func message(_ kind: PRChange.Kind) -> String { PRChange(prID: "x", ref: "TEP-1", title: "t", kind: kind).message }
        #expect(message(.jiraComment) == "JIRA - Novo comentário em TEP-1")
        #expect(message(.approved) == "GIT - PR aprovado: TEP-1")
        #expect(message(.ciFailed).hasPrefix("GIT - "))
        #expect(message(.offline).hasPrefix("REDE - "))
        #expect(message(.briefing) == "RESUMO - t")
    }

    private func pr(
        _ n: Int, role: PullRequest.Role = .authored, ci: CIState = .pending, review: ReviewState = .none, conflicts: Bool = false,
        createdAt: Date? = nil
    ) -> PullRequest {
        PullRequest(
            number: n, title: "PR \(n)", url: URL(string: "https://github.com/o/r/pull/\(n)")!, repository: "o/r",
            isDraft: false, ci: ci, review: review, hasConflicts: conflicts, role: role, createdAt: createdAt)
    }
    private func snap(authored: [PullRequest] = [], review: [PullRequest] = []) -> PullRequestSnapshot {
        PullRequestSnapshot(authored: authored, reviewRequested: review)
    }
    private func kinds(_ changes: [PRChange]) -> [PRChange.Kind] { changes.map(\.kind) }

    @Test func eachApprovingReviewRaisesItsOwnAlert() {
        func mine(_ approvers: [String]?, review: ReviewState = .reviewRequired, role: PullRequest.Role = .authored) -> PullRequest {
            PullRequest(
                number: 5, title: "PR 5", url: URL(string: "https://github.com/o/r/pull/5")!, repository: "o/r", isDraft: false, ci: .none,
                review: review, hasConflicts: false, role: role, approvers: approvers)
        }
        let old = PullRequestDiff.fingerprints(of: snap(authored: [mine(["Ana"])]))
        let changes = PullRequestDiff.changes(from: old, to: snap(authored: [mine(["ana", "Rui"])]))
        #expect(kinds(changes) == [.reviewApproved])
        #expect(changes.first?.message == "GIT - Rui aprovou #5")
        // Same approvers, or one withdrawn: nothing.
        #expect(PullRequestDiff.changes(from: old, to: snap(authored: [mine(["Ana"])])).isEmpty)
        #expect(PullRequestDiff.changes(from: old, to: snap(authored: [mine([])])).isEmpty)
        // The approval that completes the bar is announced only as "PR aprovado".
        #expect(
            kinds(PullRequestDiff.changes(from: old, to: snap(authored: [mine(["Ana", "coderabbitai"], review: .approved)]))) == [.approved]
        )
        // A cache from before approvers were stored stays quiet.
        var legacy = old; legacy[0].approvers = nil
        #expect(PullRequestDiff.changes(from: legacy, to: snap(authored: [mine(["Ana", "Rui"])])).isEmpty)
        // Someone else's PR never raises it.
        let theirs = PullRequestDiff.fingerprints(of: snap(review: [mine(["Ana"], role: .reviewRequested)]))
        #expect(PullRequestDiff.changes(from: theirs, to: snap(review: [mine(["Ana", "Rui"], role: .reviewRequested)])).isEmpty)
    }

    private func rabbit(
        _ approved: Bool = false, rejected: Bool = false, threads: Int = 0, comments: Int = 0, review: ReviewState = .reviewRequired
    ) -> PullRequest {
        PullRequest(
            number: 8, title: "PR 8", url: URL(string: "https://github.com/o/r/pull/8")!, repository: "o/r", isDraft: false, ci: .passing,
            review: review, hasConflicts: false, role: .authored, commentCount: comments, ownCommentCount: 0, approvers: [],
            approvalTally: ApprovalTally(
                humans: 0, codeRabbit: approved, decision: review, codeRabbitRejected: rejected, codeRabbitOpenThreads: threads))
    }

    @Test func codeRabbitApprovalIsAnnounced() {
        let old = PullRequestDiff.fingerprints(of: snap(authored: [rabbit()]))
        let changes = PullRequestDiff.changes(from: old, to: snap(authored: [rabbit(true)]))
        #expect(kinds(changes) == [.reviewApproved])
        #expect(changes.first?.message == "GIT - CodeRabbit aprovou #8")
        // When it completes the bar, "PR aprovado" alone.
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [rabbit(true, review: .approved)]))) == [.approved])
        // Already approved: nothing.
        let approved = PullRequestDiff.fingerprints(of: snap(authored: [rabbit(true)]))
        #expect(PullRequestDiff.changes(from: approved, to: snap(authored: [rabbit(true)])).isEmpty)
    }

    @Test func codeRabbitCommentsAndRejectionAreAnnounced() {
        let old = PullRequestDiff.fingerprints(of: snap(authored: [rabbit(threads: 1, comments: 3)]))
        // New threads: one CodeRabbit alert, not a generic "novo comentário" too.
        let commented = PullRequestDiff.changes(from: old, to: snap(authored: [rabbit(threads: 3, comments: 5)]))
        #expect(kinds(commented) == [.codeRabbit])
        #expect(commented.first?.message == "GIT - CodeRabbit deixou 2 comentários: #8")
        #expect(commented.first?.tone == .critical)
        // Rejected: CodeRabbit's alert instead of the generic "alterações pedidas".
        let rejected = PullRequestDiff.changes(
            from: old, to: snap(authored: [rabbit(rejected: true, threads: 1, comments: 4, review: .changesRequested)]))
        #expect(kinds(rejected) == [.codeRabbit])
        #expect(rejected.first?.message == "GIT - CodeRabbit pediu alterações: #8")
        // Threads resolved: quiet; someone else's comment: "novo comentário".
        #expect(PullRequestDiff.changes(from: old, to: snap(authored: [rabbit(threads: 0, comments: 3)])).isEmpty)
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [rabbit(threads: 1, comments: 4)]))) == [.newComment])
        // A cache from before these were stored stays quiet.
        var legacy = old; legacy[0].codeRabbitThreads = nil; legacy[0].codeRabbitRejected = nil; legacy[0].codeRabbitApproved = nil
        #expect(
            kinds(PullRequestDiff.changes(from: legacy, to: snap(authored: [rabbit(true, rejected: true, threads: 4, comments: 3)]))) == [])
    }

    @Test func reviewRequestsReportEveryUpdate() {
        func theirs(
            pending: Bool = true, own: ReviewState? = nil, team: ReviewState = .reviewRequired, commit: String = "a", comments: Int = 0
        ) -> PullRequest {
            PullRequest(
                number: 9, title: "PR 9", url: URL(string: "https://github.com/o/r/pull/9")!, repository: "o/r", isDraft: false,
                ci: .passing,
                review: own ?? team, hasConflicts: false, role: .reviewRequested, commentCount: comments, reviewPending: pending,
                teamReview: team, ownCommentCount: 0, ownReview: own, headCommit: commit)
        }
        let reviewed = PullRequestDiff.fingerprints(of: snap(review: [theirs(pending: false, own: .changesRequested)]))
        // Asked again after the user's verdict.
        #expect(
            kinds(PullRequestDiff.changes(from: reviewed, to: snap(review: [theirs(pending: true, own: .changesRequested)]))) == [
                .reviewRequested
            ])
        // New commits after the verdict.
        #expect(
            kinds(PullRequestDiff.changes(from: reviewed, to: snap(review: [theirs(pending: false, own: .changesRequested, commit: "b")])))
                == [.newCommits])
        // Someone else's comment.
        #expect(
            kinds(PullRequestDiff.changes(from: reviewed, to: snap(review: [theirs(pending: false, own: .changesRequested, comments: 1)])))
                == [.newComment])
        // The team approved it: only the merge is left.
        #expect(
            kinds(
                PullRequestDiff.changes(from: reviewed, to: snap(review: [theirs(pending: false, own: .changesRequested, team: .approved)]))
            ) == [.approved])
        // Before the user's verdict, pushes are not news.
        let pending = PullRequestDiff.fingerprints(of: snap(review: [theirs()]))
        #expect(PullRequestDiff.changes(from: pending, to: snap(review: [theirs(commit: "b")])).isEmpty)
        // A mention that turns into a review request.
        let mention = PullRequestDiff.fingerprints(
            of: PullRequestSnapshot(mentions: [
                PullRequest(
                    number: 9, title: "PR 9", url: URL(string: "https://github.com/o/r/pull/9")!, repository: "o/r", isDraft: false,
                    ci: .passing, review: .none, hasConflicts: false, role: .mentioned)
            ]))
        #expect(kinds(PullRequestDiff.changes(from: mention, to: snap(review: [theirs()]))) == [.reviewRequested])
    }

    @Test func eachApprovalIsAnnouncedOnlyOnce() {
        func mine(_ approvers: [String]) -> PullRequest {
            PullRequest(
                number: 6, title: "PR 6", url: URL(string: "https://github.com/o/r/pull/6")!, repository: "o/r", isDraft: false, ci: .none,
                review: .reviewRequired, hasConflicts: false, role: .authored, approvers: approvers)
        }
        // Readings in a row, each one's baseline kept from the last, as the store does.
        var baseline = PullRequestDiff.fingerprints(of: snap(authored: [mine([])]))
        func read(_ approvers: [String]) -> [PRChange.Kind] {
            let fresh = snap(authored: [mine(approvers)])
            defer { baseline = PullRequestDiff.fingerprints(of: fresh, keeping: baseline) }
            return kinds(PullRequestDiff.changes(from: baseline, to: fresh))
        }
        #expect(read(["Ana"]) == [.reviewApproved])
        #expect(read(["Ana"]).isEmpty)  // nothing new on the next reading
        #expect(read([]).isEmpty)  // dismissed by a new push…
        #expect(read(["Ana"]).isEmpty)  // …and approved again: already announced
        #expect(read(["Ana", "Rui"]) == [.reviewApproved])  // someone new still is
        #expect(baseline.first?.approvers == ["ana", "rui"])
    }

    @Test func approversAreNamedFromApprovingReviewsWithoutTheUser() {
        let node: [String: Any] = [
            "latestOpinionatedReviews": [
                "nodes": [
                    ["state": "APPROVED", "author": ["login": "ana", "name": "Ana Silva"]],
                    ["state": "CHANGES_REQUESTED", "author": ["login": "rui"]],
                    ["state": "APPROVED", "author": ["login": "me"]],
                    ["state": "APPROVED", "author": ["login": "coderabbitai"]],
                ]
            ]
        ]
        #expect(GitHubParser.approvers(in: node, excluding: "ME") == ["Ana Silva"])  // CodeRabbit has its own icon
    }

    @Test func myOwnCommentsDoNotRaiseNewComment() {
        func mine(comments: Int, own: Int) -> PullRequest {
            PullRequest(
                number: 9, title: "PR 9", url: URL(string: "https://github.com/o/r/pull/9")!, repository: "o/r", isDraft: false, ci: .none,
                review: .none, hasConflicts: false, role: .authored, commentCount: comments, ownCommentCount: own)
        }
        let old = PullRequestDiff.fingerprints(of: snap(authored: [mine(comments: 4, own: 2)]))
        // Two more comments, both mine: nothing. One of theirs among them: alert.
        #expect(PullRequestDiff.changes(from: old, to: snap(authored: [mine(comments: 6, own: 4)])).isEmpty)
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [mine(comments: 6, own: 3)]))) == [.newComment])
        // A cache from before the own count existed compares the total, as it always did.
        var legacy = old; legacy[0].ownCommentCount = nil
        #expect(kinds(PullRequestDiff.changes(from: legacy, to: snap(authored: [mine(comments: 5, own: 0)]))) == [.newComment])
    }

    @Test func alreadyReviewedPullRequestDoesNotRaiseNewReview() {
        let done = PullRequest(
            number: 3, title: "PR 3", url: URL(string: "https://github.com/o/r/pull/3")!, repository: "o/r",
            isDraft: false, ci: .none, review: .approved, hasConflicts: false, role: .reviewRequested, reviewPending: false)
        let old = PullRequestDiff.fingerprints(of: snap())
        #expect(PullRequestDiff.changes(from: old, to: snap(review: [done])).isEmpty)
        // A request that is still pending keeps alerting even when others already rejected the PR.
        let pending = pr(4, role: .reviewRequested, review: .changesRequested)
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(review: [pending]))) == [.reviewRequested])
    }

    @Test func pullRequestStillOpenButUnlistedIsNotAnnouncedAsClosed() {
        let old = PullRequestDiff.fingerprints(of: snap(review: [pr(5, role: .reviewRequested)]))
        let now = PullRequestSnapshot(unlistedOpenIDs: ["https://github.com/o/r/pull/5"])
        #expect(PullRequestDiff.changes(from: old, to: now).isEmpty)
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap())) == [.left])
    }

    /// With a low limit PRs move in and out of the reading as others are updated: that is neither "closed" nor "new".
    @Test func pullRequestPastTheLimitIsNeitherClosedNorNew() {
        let day = Date(timeIntervalSince1970: 1_000_000)
        func review(_ n: Int, _ updated: TimeInterval, role: PullRequest.Role = .reviewRequested) -> PullRequest {
            PullRequest(
                number: n, title: "PR \(n)", url: URL(string: "https://github.com/o/r/pull/\(n)")!, repository: "o/r", isDraft: false,
                ci: .none, review: .reviewRequired, hasConflicts: false, role: role, updatedAt: day + updated)
        }
        let before = PullRequestDiff.fingerprints(of: snap(review: [review(1, 100), review(2, 50)]))
        let cut = PullRequestSnapshot(reviewRequested: [review(3, 200), review(1, 100)], cutoffs: [.reviewRequested: day + 100])
        #expect(PullRequestDiff.changes(from: before, to: cut).map(\.prID) == [review(3, 0).id])  // 3 is new, 2 only fell past the limit
        let kept = PullRequestDiff.fingerprints(of: cut, keeping: before)
        #expect(Set(kept.map(\.ref)) == ["#1", "#2", "#3"])

        // 1 closes (it was newer than the cutoff, so it would still be listed) and 2 is back: only 1 is announced.
        let after = PullRequestSnapshot(reviewRequested: [review(3, 200), review(2, 50)], cutoffs: [.reviewRequested: day + 50])
        let changes = PullRequestDiff.changes(from: kept, to: after, cutoffs: cut.cutoffs)
        #expect(changes.map(\.kind) == [.left] && changes.map(\.ref) == ["#1"])

        // 4 was never read because it was past the last reading's limit; 5 asks for the review since then.
        let raised = snap(review: [review(5, 300), review(3, 200), review(2, 50), review(4, 20)])
        let entering = PullRequestDiff.changes(
            from: PullRequestDiff.fingerprints(of: after), to: raised, cutoffs: after.cutoffs)
        #expect(entering.map(\.ref) == ["#5"])
    }

    @Test func mergedPastTheLimitIsAnnouncedOnce() {
        let day = Date(timeIntervalSince1970: 1_000_000)
        func mine(_ n: Int, _ updated: TimeInterval) -> PullRequest {
            PullRequest(
                number: n, title: "PR \(n)", url: URL(string: "https://github.com/o/r/pull/\(n)")!, repository: "o/r", isDraft: false,
                ci: .none, review: .none, hasConflicts: false, role: .authored, updatedAt: day + updated)
        }
        let before = PullRequestDiff.fingerprints(of: snap(authored: [mine(1, 100), mine(2, 50)]))
        let now = PullRequestSnapshot(authored: [mine(3, 200)], mergedIDs: [mine(2, 0).id], cutoffs: [.authored: day + 200])
        #expect(kinds(PullRequestDiff.changes(from: before, to: now)) == [.merged])
        #expect(PullRequestDiff.fingerprints(of: now, keeping: before).map(\.ref) == ["#3", "#1"])
    }

    @Test func noCacheIsOnlyABaseline() {
        #expect(
            PullRequestDiff.changes(from: nil, to: snap(authored: [pr(1, ci: .failing)], review: [pr(2, role: .reviewRequested)])).isEmpty)
    }

    @Test func unchangedReportsNothing() {
        let s = snap(authored: [pr(1, ci: .passing)], review: [pr(2, role: .reviewRequested)])
        #expect(PullRequestDiff.changes(from: PullRequestDiff.fingerprints(of: s), to: s).isEmpty)
    }

    private let lastReading = Date(timeIntervalSince1970: 1_800_000_000)
    private var justOpened: Date { lastReading.addingTimeInterval(60) }

    @Test func newReviewRequestAndNewOwnPRAreReported() {
        let old = PullRequestDiff.fingerprints(of: snap())
        let changes = PullRequestDiff.changes(
            from: old, to: snap(authored: [pr(1, ci: .none, createdAt: justOpened)], review: [pr(2, role: .reviewRequested)]),
            since: lastReading)
        #expect(kinds(changes) == [.prOpened, .reviewRequested])
        #expect(changes.map(\.ref) == ["#1", "#2"])
        #expect(changes.first?.message == "GIT - PR aberto: #1")
    }

    @Test func newOwnPRAlsoReportsWhereItsCIAndConflictsStand() {
        let old = PullRequestDiff.fingerprints(of: snap())
        func opened(_ pr: PullRequest) -> [PRChange.Kind] {
            kinds(PullRequestDiff.changes(from: old, to: snap(authored: [pr]), since: lastReading))
        }
        #expect(opened(pr(1, ci: .pending, createdAt: justOpened)) == [.prOpened, .ciStarted])
        #expect(opened(pr(1, ci: .failing, createdAt: justOpened)) == [.prOpened, .ciFailed])
        #expect(opened(pr(1, ci: .passing, createdAt: justOpened)) == [.prOpened])
        #expect(opened(pr(1, ci: .none, conflicts: true, createdAt: justOpened)) == [.prOpened, .conflicts])
    }

    @Test func anOlderOwnPREnteringTheListIsNotAnnouncedAsOpened() {
        let old = PullRequestDiff.fingerprints(of: snap())
        func entered(_ created: Date?, since: Date?) -> [PRChange.Kind] {
            let now = snap(authored: [pr(1, ci: .failing, conflicts: true, createdAt: created)])
            return kinds(PullRequestDiff.changes(from: old, to: now, since: since))
        }
        // Another filter or account, or a PR that was past the read limit: opened long before the last reading.
        #expect(entered(lastReading.addingTimeInterval(-86_400), since: lastReading).isEmpty)
        // GitHub's search lists a new PR some minutes late, when a reading without it was already made.
        #expect(entered(lastReading.addingTimeInterval(-5 * 60), since: lastReading) == [.prOpened, .ciFailed, .conflicts])
        // Unknown dates (the first reading after an update) stay quiet.
        #expect(entered(nil, since: lastReading).isEmpty)
        #expect(entered(justOpened, since: nil).isEmpty)
    }

    @Test func aPushReportsCIAgainEvenWhenItsStateDidNotChange() {
        func mine(_ commit: String?, _ ci: CIState) -> PullRequestSnapshot {
            snap(authored: [
                PullRequest(
                    number: 1, title: "PR 1", url: URL(string: "https://github.com/o/r/pull/1")!, repository: "o/r", isDraft: false,
                    ci: ci, review: .none, hasConflicts: false, role: .authored, headCommit: commit)
            ])
        }
        func after(_ ci: CIState, to next: PullRequestSnapshot) -> [PRChange.Kind] {
            kinds(PullRequestDiff.changes(from: PullRequestDiff.fingerprints(of: mine("a", ci)), to: next))
        }
        // The new commit's CI started and finished between two readings.
        #expect(after(.passing, to: mine("b", .passing)) == [.ciPassed])
        #expect(after(.failing, to: mine("b", .failing)) == [.ciFailed])
        #expect(after(.pending, to: mine("b", .pending)) == [.ciStarted])
        #expect(after(.passing, to: mine("b", .none)).isEmpty)
        // Same or unknown commit: only a change of state counts.
        #expect(after(.passing, to: mine("a", .passing)).isEmpty)
        #expect(after(.passing, to: mine(nil, .passing)).isEmpty)
    }

    @Test func ciReviewAndConflictTransitionsOnOwnPRs() {
        let old = PullRequestDiff.fingerprints(of: snap(authored: [pr(1, ci: .pending)]))
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [pr(1, ci: .failing)]))) == [.ciFailed])
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [pr(1, ci: .passing)]))) == [.ciPassed])
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [pr(1, review: .approved)]))) == [.approved])
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [pr(1, review: .changesRequested)]))) == [.changesRequested])
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap(authored: [pr(1, conflicts: true)]))) == [.conflicts])
    }

    @Test func ciStartingOnOwnPRIsReportedOnce() {
        let old = PullRequestDiff.fingerprints(of: snap(authored: [pr(1, ci: .passing)]))
        let running = snap(authored: [pr(1, ci: .pending)])
        #expect(kinds(PullRequestDiff.changes(from: old, to: running)) == [.ciStarted])
        #expect(PullRequestDiff.changes(from: PullRequestDiff.fingerprints(of: running), to: running).isEmpty)
    }

    @Test func runningCIShortensTheNextReading() {
        #expect(snap(authored: [pr(1, ci: .pending)]).nextRefresh(after: 120) == PullRequestSnapshot.ciRunningRefresh)
        #expect(snap(authored: [pr(1, ci: .passing)]).nextRefresh(after: 120) == 120)
        // Someone else's PR waiting on CI is not the user's to watch.
        #expect(snap(review: [pr(2, role: .reviewRequested, ci: .pending)]).nextRefresh(after: 120) == 120)
    }

    @Test func alreadyFailingDoesNotRepeat() {
        let s = snap(authored: [pr(1, ci: .failing)])
        #expect(PullRequestDiff.changes(from: PullRequestDiff.fingerprints(of: s), to: s).isEmpty)
    }

    @Test func reviewRequestsOnlyReportArrivalAndDeparture() {
        let old = PullRequestDiff.fingerprints(of: snap(review: [pr(2, role: .reviewRequested, ci: .pending)]))
        #expect(PullRequestDiff.changes(from: old, to: snap(review: [pr(2, role: .reviewRequested, ci: .failing)])).isEmpty)
        #expect(kinds(PullRequestDiff.changes(from: old, to: snap())) == [.left])
    }

    @Test func removedPRIsReportedAsLeft() {
        let old = PullRequestDiff.fingerprints(of: snap(authored: [pr(1)]))
        let changes = PullRequestDiff.changes(from: old, to: snap())
        #expect(kinds(changes) == [.left])
        #expect(changes.first?.tone == .neutral)
    }

    @Test func mergeShowsTheTitleAndSomeoneElsesClosedPRShowsWhoOpenedIt() {
        let theirs = PullRequest(
            number: 7, title: "PR 7", url: URL(string: "https://github.com/o/r/pull/7")!, repository: "o/r",
            isDraft: false, ci: .none, review: .none, hasConflicts: false, role: .reviewRequested, author: "Luís Pedro Costa")
        let old = PullRequestDiff.fingerprints(of: snap(authored: [pr(1), pr(2)], review: [theirs]))
        let changes = PullRequestDiff.changes(from: old, to: PullRequestSnapshot(mergedIDs: ["https://github.com/o/r/pull/1"]))
        #expect(
            changes.map(\.message) == [
                "GIT - PR merged: #1 PR 1",
                "GIT - PR #2 saiu da lista",
                "GIT - PR #7 de LC foi aceito",
            ])
    }

    @Test func toneOrderingPutsFailuresFirst() {
        #expect(PRChange.Tone.critical > .warning && PRChange.Tone.warning > .info && PRChange.Tone.info > .success)
    }

    @Test func unknownMergeabilityKeepsThePreviousConflictState() {
        func pr(_ conflicts: Bool, known: Bool) -> PullRequest {
            PullRequest(
                number: 1, title: "t", url: URL(string: "https://github.com/o/r/pull/1")!, repository: "o/r", isDraft: false,
                ci: .passing, review: .none, hasConflicts: conflicts, role: .authored, conflictsKnown: known)
        }
        let before = PullRequestDiff.fingerprints(of: PullRequestSnapshot(authored: [pr(true, known: true)]))
        let unknown = PullRequestSnapshot(authored: [pr(false, known: false)]).resolvingUnknownConflicts(using: before)
        #expect(unknown.authored[0].hasConflicts)
        let known = PullRequestSnapshot(authored: [pr(false, known: true)]).resolvingUnknownConflicts(using: before)
        #expect(!known.authored[0].hasConflicts)
    }
}
