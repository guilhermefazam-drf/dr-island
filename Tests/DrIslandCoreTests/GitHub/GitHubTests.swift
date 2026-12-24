import Foundation
import Testing

@testable import DrIslandCore

@Suite struct GitHubParsingTests {
    private let sample = """
        {"data":{
          "authored":{"nodes":[
            {"number":12,"title":"Fix login","url":"https://github.com/acme/app/pull/12","isDraft":false,
             "reviewDecision":"CHANGES_REQUESTED","mergeable":"MERGEABLE","repository":{"nameWithOwner":"acme/app"},
             "commits":{"nodes":[{"commit":{"statusCheckRollup":{"state":"SUCCESS"}}}]}},
            {"number":13,"title":"WIP thing","url":"https://github.com/acme/app/pull/13","isDraft":true,
             "reviewDecision":null,"mergeable":"CONFLICTING","repository":{"nameWithOwner":"acme/app"},
             "commits":{"nodes":[{"commit":{"statusCheckRollup":null}}]}},
            {"number":14,"title":"Broken CI","url":"https://github.com/acme/api/pull/14","isDraft":false,
             "reviewDecision":"APPROVED","mergeable":"MERGEABLE","repository":{"nameWithOwner":"acme/api"},
             "commits":{"nodes":[{"commit":{"statusCheckRollup":{"state":"FAILURE"}}}]}},
            {}
          ]},
          "review":{"nodes":[
            {"number":99,"title":"Review me","url":"https://github.com/acme/web/pull/99","isDraft":false,
             "reviewDecision":"REVIEW_REQUIRED","mergeable":"UNKNOWN","repository":{"nameWithOwner":"acme/web"},
             "commits":{"nodes":[{"commit":{"statusCheckRollup":{"state":"PENDING"}}}]}}
          ]}
        }}
        """

    @Test func parsesStatesAndSkipsEmptyNodes() throws {
        let snap = try GitHubParser.parse(Data(sample.utf8))
        #expect(snap.authored.count == 3)
        #expect(snap.authored[0].review == .changesRequested && snap.authored[0].ci == .passing)
        #expect(snap.authored[1].isDraft && snap.authored[1].hasConflicts && snap.authored[1].ci == .none)
        #expect(snap.authored[2].ci == .failing && snap.authored[2].repository == "acme/api")
        #expect(snap.reviewRequested.count == 1)
        #expect(snap.reviewRequested[0].ci == .pending && snap.reviewRequested[0].review == .reviewRequired)
    }

    @Test func keepsPullRequestsIWasAskedToReviewUntilIApprove() throws {
        func node(_ n: Int, _ state: String, asked: String? = nil) -> String {
            let events = asked.map { #","timelineItems":{"nodes":[{"requestedReviewer":{"login":"\#($0)"}}]}"# } ?? ""
            return
                #"{"number":\#(n),"title":"t","url":"https://github.com/a/b/pull/\#(n)","state":"OPEN","reviewDecision":"REVIEW_REQUIRED","repository":{"nameWithOwner":"a/b"},"latestOpinionatedReviews":{"nodes":[{"state":"\#(state)","author":{"login":"Me"}}]}\#(events)}"#
        }
        // 1 requested; 2 asked, only commented; 3 approved; 4 changes requested; 5 asked, review dismissed;
        // 6 commented without being asked; 7 approved and asked again (pending).
        let reviewed = [
            node(2, "COMMENTED", asked: "me"), node(3, "APPROVED", asked: "me"), node(4, "CHANGES_REQUESTED"),
            node(5, "DISMISSED", asked: "Me"), node(6, "COMMENTED", asked: "other"), node(7, "APPROVED", asked: "me"),
        ].joined(separator: ",")
        let json =
            #"{"data":{"viewer":{"login":"me"},"review":{"nodes":[\#(node(1, "COMMENTED")),\#(node(7, "APPROVED"))]},"reviewed":{"nodes":[\#(reviewed)]}}}"#
        let snap = try GitHubParser.parse(Data(json.utf8))
        #expect(snap.reviewRequested.map(\.number) == [1, 7, 2, 4, 5])
        #expect(snap.reviewRequested.map(\.reviewPending) == [true, true, false, false, false])
        // Still open, only no longer listed: leaving the list must not read as "closed".
        #expect(snap.unlistedOpenIDs == ["https://github.com/a/b/pull/3", "https://github.com/a/b/pull/6"])
    }

    @Test func readsTheLatestCommit() throws {
        let node =
            #"{"number":1,"title":"t","url":"https://github.com/a/b/pull/1","state":"OPEN","repository":{"nameWithOwner":"a/b"},"commits":{"nodes":[{"commit":{"oid":"abc123","statusCheckRollup":{"state":"SUCCESS"}}}]}}"#
        let pr = try GitHubParser.parse(Data(#"{"data":{"authored":{"nodes":[\#(node)]}}}"#.utf8)).authored.first
        #expect(pr?.headCommit == "abc123")
        #expect(pr?.ci == .passing)
        #expect(GitHubClient.fragment.contains("commit { oid statusCheckRollup"))
    }

    @Test func codeRabbitIsFlaggedWhenItRejectsOrLeavesOpenThreads() throws {
        func node(_ n: Int, rabbit: String, threads: [(resolved: Bool, by: String)]) -> String {
            let list = threads.map { #"{"isResolved":\#($0.resolved),"comments":{"nodes":[{"author":{"login":"\#($0.by)"}}]}}"# }.joined(
                separator: ",")
            return
                #"{"number":\#(n),"title":"t","url":"https://github.com/a/b/pull/\#(n)","state":"OPEN","reviewDecision":"REVIEW_REQUIRED","repository":{"nameWithOwner":"a/b"},"latestOpinionatedReviews":{"nodes":[{"state":"\#(rabbit)","author":{"login":"coderabbitai"}}]},"reviewThreads":{"nodes":[\#(list)]}}"#
        }
        let nodes = [
            node(1, rabbit: "APPROVED", threads: [(true, "coderabbitai"), (false, "ana")]),  // resolved, or someone else's
            node(2, rabbit: "CHANGES_REQUESTED", threads: []),
            node(3, rabbit: "COMMENTED", threads: [(false, "coderabbitai"), (false, "coderabbitai[bot]"), (true, "coderabbitai")]),
        ].joined(separator: ",")
        let tallies = try GitHubParser.parse(Data(#"{"data":{"authored":{"nodes":[\#(nodes)]}}}"#.utf8)).authored.compactMap(
            \.approvalTally)
        #expect(tallies.map(\.codeRabbitFlagged) == [false, true, true])
        #expect(tallies.map(\.codeRabbitRejected) == [false, true, false])
        #expect(tallies.map(\.codeRabbitOpenThreads) == [0, 0, 2])
    }

    @Test func approvedNeedsCodeRabbitAndOnePersonOrTwoWithSecondReview() throws {
        func node(_ n: Int, _ decision: String, _ reviews: [(String, String)]) -> String {
            let list = reviews.map { #"{"state":"\#($0.1)","author":{"login":"\#($0.0)"}}"# }.joined(separator: ",")
            return
                #"{"number":\#(n),"title":"t","url":"https://github.com/a/b/pull/\#(n)","state":"OPEN","reviewDecision":"\#(decision)","repository":{"nameWithOwner":"a/b"},"latestOpinionatedReviews":{"nodes":[\#(list)]}}"#
        }
        let nodes = [
            node(1, "APPROVED", [("ana", "APPROVED")]),  // one person: not enough
            node(2, "APPROVED", [("ana", "APPROVED"), ("rui", "APPROVED")]),  // no CodeRabbit
            node(3, "APPROVED", [("ana", "APPROVED"), ("coderabbitai", "APPROVED")]),  // only one person
            node(4, "APPROVED", [("ana", "APPROVED"), ("rui", "APPROVED"), ("coderabbitai", "APPROVED")]),  // the bar
            node(5, "REVIEW_REQUIRED", [("ana", "APPROVED"), ("rui", "APPROVED"), ("CodeRabbitAI", "APPROVED")]),
            // a requested change wins
            node(6, "CHANGES_REQUESTED", [("ana", "APPROVED"), ("rui", "APPROVED"), ("coderabbitai", "CHANGES_REQUESTED")]),
            node(7, "APPROVED", [("ana", "APPROVED"), ("rui", "APPROVED"), ("coderabbitai", "COMMENTED")]),
        ].joined(separator: ",")
        let snap = try GitHubParser.parse(Data(#"{"data":{"authored":{"nodes":[\#(nodes)]}}}"#.utf8))
        // By default CodeRabbit and one person are enough.
        #expect(
            snap.authored.map(\.review) == [
                .reviewRequired, .reviewRequired, .approved, .approved, .approved, .changesRequested, .reviewRequired,
            ])
        #expect(snap.authored[2].approvalTally == ApprovalTally(humans: 1, codeRabbit: true, decision: .approved))
        // With `2nd_review` on the Jira task (key in the title) two people are needed.
        let titled = try GitHubParser.parse(
            Data(
                #"{"data":{"authored":{"nodes":[\#(nodes)]}}}"#.replacingOccurrences(of: #""title":"t""#, with: #""title":"TEP-1 t""#).utf8)
        )
        let strict = titled.requiringApprovals(secondReviewKeys: ["TEP-1"])
        #expect(
            strict.authored.map(\.review) == [
                .reviewRequired, .reviewRequired, .reviewRequired, .approved, .approved, .changesRequested, .reviewRequired,
            ])
        #expect(strict.authored.allSatisfy { $0.requiredHumanApprovals == 2 })
        #expect(titled.requiringApprovals(secondReviewKeys: ["TEP-2"]).authored[2].review == .approved)
    }

    @Test func countsMyOwnCommentsOnAPullRequest() throws {
        let node =
            #"{"number":1,"title":"t","url":"https://github.com/a/b/pull/1","state":"OPEN","totalCommentsCount":6,"repository":{"nameWithOwner":"a/b"},"comments":{"nodes":[{"author":{"login":"coderabbitai"}},{"author":{"login":"Me"}}]},"reviews":{"nodes":[{"author":{"login":"me"},"body":""},{"author":{"login":"me"},"body":"ok"},{"author":{"login":"ana"},"body":"x"}]},"reviewThreads":{"nodes":[{"comments":{"nodes":[{"author":{"login":"ana"}},{"author":{"login":"me"}}]}}]}}"#
        let snap = try GitHubParser.parse(Data(#"{"data":{"viewer":{"login":"me"},"authored":{"nodes":[\#(node)]}}}"#.utf8))
        // conversation 1 + review body 1 + inline 1
        #expect(snap.authored[0].ownCommentCount == 3)
    }

    @Test func ownerLabelsAreMeOrInitials() {
        #expect(Owner.label(name: "Luís Pedro Bettencourt Costa", isMine: false) == "LC")
        #expect(Owner.label(name: "luisinhoc", isMine: false) == "LU")
        #expect(Owner.label(name: "Guilherme Fazam", isMine: true) == nil)
        #expect(Owner.label(name: nil, isMine: false) == nil)
    }

    @Test func pullRequestsKnowTheirAuthor() throws {
        func node(_ n: Int, _ author: String) -> String {
            #"{"number":\#(n),"title":"t","url":"https://github.com/a/b/pull/\#(n)","state":"OPEN","reviewDecision":"REVIEW_REQUIRED","repository":{"nameWithOwner":"a/b"},"author":\#(author)}"#
        }
        let json =
            #"{"data":{"viewer":{"login":"me"},"authored":{"nodes":[\#(node(1, #"{"login":"me","name":"Eu Mesmo"}"#))]},"review":{"nodes":[\#(node(2, #"{"login":"luisinhoc","name":"Luís Costa"}"#)),\#(node(3, #"{"login":"bot"}"#))]}}}"#
        let snap = try GitHubParser.parse(Data(json.utf8))
        #expect(snap.authored[0].isMine && snap.authored[0].author == "Eu Mesmo")
        #expect(snap.reviewRequested.map(\.isMine) == [false, false])
        #expect(snap.reviewRequested.map(\.author) == ["Luís Costa", "bot"])
    }

    @Test func attentionLevels() throws {
        let snap = try GitHubParser.parse(Data(sample.utf8))
        #expect(snap.authored[0].attention == .warning)  // changes requested
        #expect(snap.authored[1].attention == .warning)  // conflicts
        #expect(snap.authored[2].attention == .critical)  // CI failing
        #expect(snap.reviewRequested[0].attention == .none)
        #expect(snap.attention == .critical)
    }

    @Test func dropsMergedAndClosedPullRequests() throws {
        func node(_ number: Int, _ state: String) -> String {
            #"{"number":\#(number),"title":"t","url":"https://github.com/a/b/pull/\#(number)","state":"\#(state)","repository":{"nameWithOwner":"a/b"}}"#
        }
        let json =
            #"{"data":{"authored":{"nodes":[\#(node(1, "OPEN")),\#(node(2, "MERGED")),\#(node(3, "CLOSED"))]},"review":{"nodes":[\#(node(4, "MERGED")),\#(node(5, "OPEN"))]}}}"#
        let snap = try GitHubParser.parse(Data(json.utf8))
        #expect(snap.authored.map(\.number) == [1])
        #expect(snap.reviewRequested.map(\.number) == [5])
    }

    @Test func aMergedPRStillInTheOpenSearchCountsAsMerged() throws {
        func node(_ number: Int, _ state: String) -> String {
            #"{"number":\#(number),"title":"t","url":"https://github.com/a/b/pull/\#(number)","state":"\#(state)","repository":{"nameWithOwner":"a/b"}}"#
        }
        let json = #"{"data":{"authored":{"nodes":[\#(node(1, "MERGED")),\#(node(2, "CLOSED"))]},"merged":{"nodes":[]}}}"#
        let snapshot = try GitHubParser.parse(Data(json.utf8))
        #expect(snapshot.authored.isEmpty)
        #expect(snapshot.mergedIDs == ["https://github.com/a/b/pull/1"])
    }

    @Test func readsWhenItWasOpened() throws {
        let node =
            #"{"number":1,"title":"t","url":"https://github.com/a/b/pull/1","state":"OPEN","createdAt":"2026-12-01T10:00:00Z","repository":{"nameWithOwner":"a/b"}}"#
        let snapshot = try GitHubParser.parse(Data(#"{"data":{"authored":{"nodes":[\#(node)]}}}"#.utf8))
        #expect(snapshot.authored.first?.createdAt == ISO8601DateFormatter().date(from: "2026-12-01T10:00:00Z"))
        #expect(GitHubClient.fragment.contains("createdAt"))
        // Settling the conflicts copies each PR: the date must survive it.
        #expect(snapshot.resolvingUnknownConflicts(using: []).authored.first?.createdAt != nil)
        let was = PullRequestDiff.fingerprints(of: snapshot)
        #expect(snapshot.resolvingUnknownConflicts(using: was).authored.first?.createdAt != nil)
    }

    @Test func missingReviewAliasIsEmpty() throws {
        let snap = try GitHubParser.parse(Data(#"{"data":{"authored":{"nodes":[]}}}"#.utf8))
        #expect(snap.authored.isEmpty && snap.reviewRequested.isEmpty && snap.attention == .none)
    }

    @Test func invalidPayloadThrows() {
        #expect(throws: Error.self) { try GitHubParser.parse(Data(#"{"errors":[]}"#.utf8)) }
    }
}

@Suite struct GitHubQueryTests {
    @Test func scopeQualifiers() {
        #expect(GitHubClient.scopeQualifiers("") == "")
        #expect(GitHubClient.scopeQualifiers("acme, acme/app") == "org:acme repo:acme/app")
        #expect(GitHubClient.scopeQualifiers("ok, bad one;rm") == "org:ok")
    }

    @Test func argumentsIncludeReviewOnlyWhenEnabled() {
        let on = GitHubClient.arguments(for: .init(includeReviewRequests: true, scope: "acme"))
        #expect(on.contains("r=review-requested:@me is:pr is:open archived:false sort:updated-desc org:acme"))
        #expect(on.contains("a=author:@me is:pr is:open archived:false sort:updated-desc org:acme"))
        let off = GitHubClient.arguments(for: .init(includeReviewRequests: false))
        #expect(!off.contains { $0.hasPrefix("r=") })
        #expect(!(off.last ?? "").contains("review:"))
    }

    @Test func limitIsClamped() {
        #expect(GitHubClient.arguments(for: .init(limit: 500)).contains("n=50"))
        #expect(GitHubClient.arguments(for: .init(limit: 0)).contains("n=1"))
    }

    /// Only a search GitHub cut short has a cutoff: the oldest update it returned.
    @Test func aSearchCutAtTheLimitKnowsItsOldestUpdate() throws {
        func node(_ n: Int, _ updated: String) -> String {
            #"{"number":\#(n),"title":"t","url":"https://github.com/a/b/pull/\#(n)","state":"OPEN","updatedAt":"\#(updated)","repository":{"nameWithOwner":"a/b"}}"#
        }
        let two = node(1, "2026-12-24T10:00:00Z") + "," + node(2, "2026-12-23T10:00:00Z")
        let json =
            #"{"data":{"authored":{"issueCount":5,"nodes":[\#(two)]},"review":{"issueCount":2,"nodes":[\#(two)]}}}"#
        let snap = try GitHubParser.parse(Data(json.utf8))
        #expect(snap.cutoffs == [.authored: ISO8601DateFormatter().date(from: "2026-12-23T10:00:00Z")!])
        #expect(snap.authored.first?.updatedAt == ISO8601DateFormatter().date(from: "2026-12-24T10:00:00Z")!)
        let query = GitHubClient.arguments(for: .init()).last ?? ""
        #expect(query.contains("issueCount") && query.contains("updatedAt"))
    }

    @Test func errorClassification() {
        #expect(GitHubClient.classify(stderr: "To get started with GitHub CLI, please run:  gh auth login", status: 4) == .notAuthenticated)
        #expect(GitHubClient.classify(stderr: "HTTP 401: Bad credentials", status: 1) == .notAuthenticated)
        #expect(GitHubClient.classify(stderr: "boom\nmore", status: 1) == .failed("boom"))
    }
}

@Suite struct ApprovalRuleTests {
    @Test func secondReviewLabelNeedsTwoPeople() {
        #expect(ApprovalRule.requiredHumans(title: "TEP-12 - Fix", secondReviewKeys: ["TEP-12"]) == 2)
        #expect(ApprovalRule.requiredHumans(title: "TEP-12 - Fix", secondReviewKeys: ["TEP-120"]) == 1)
        #expect(ApprovalRule.requiredHumans(title: "Sem chave", secondReviewKeys: ["TEP-12"]) == 1)
    }

    @Test func myOwnVerdictStaysWhenTheBarChanges() {
        let pr = PullRequest(
            number: 1, title: "TEP-1", url: URL(string: "https://github.com/a/b/pull/1")!, repository: "a/b", isDraft: false,
            ci: .passing, review: .approved, hasConflicts: false, role: .reviewRequested, teamReview: .approved,
            approvalTally: ApprovalTally(humans: 1, codeRabbit: true, decision: .approved), ownReview: .approved)
        let strict = pr.requiring(humans: 2)
        #expect(strict.review == .approved && strict.teamReview == .reviewRequired)
    }
}
