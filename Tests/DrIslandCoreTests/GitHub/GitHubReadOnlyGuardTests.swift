import Foundation
import Testing

@testable import DrIslandCore

@Suite struct GitHubReadOnlyGuardTests {
    private func allowed(_ args: [String], gist: Bool = false) -> Bool {
        (try? GitHubReadOnlyGuard.validate(args, allowGistWrite: gist)) != nil
    }

    // MARK: What the app really sends

    @Test func everyQueryTheClientBuildsIsAllowed() throws {
        for review in [true, false] {
            for mentions in [true, false] {
                let args = GitHubClient.arguments(
                    for: GitHubClient.Options(includeReviewRequests: review, scope: "acme,acme/app", includeMentions: mentions))
                try GitHubReadOnlyGuard.validate(args)
            }
        }
    }

    @Test func theGistSyncCallsAreAllowedOnlyWithTheGistFlag() {
        let reads = [["api", "user", "--jq", ".login"], ["api", "gists", "--paginate", "--jq", ".[] | .id"], ["api", "gists/abc123"]]
        for args in reads { #expect(allowed(args)) }
        let create = ["api", "gists", "--method", "POST", "--input", "-"]
        let update = ["api", "gists/abc123", "--method", "PATCH", "--input", "-"]
        #expect(!allowed(create) && !allowed(update))
        #expect(allowed(create, gist: true) && allowed(update, gist: true))
    }

    // MARK: Refused

    @Test(arguments: [
        ["pr", "merge", "1"], ["repo", "delete", "acme/app"], ["issue", "create"], ["auth", "logout"], ["pr", "comment", "1"],
        ["api"], [],
    ])
    func onlyGhApiRuns(args: [String]) {
        #expect(!allowed(args))
        #expect(!allowed(args, gist: true))
    }

    @Test(arguments: [
        ["api", "repos/acme/app/issues", "--method", "POST"], ["api", "repos/acme/app/pulls/1", "-X", "PATCH"],
        ["api", "repos/acme/app/pulls/1/merge", "--method", "PUT"], ["api", "repos/acme/app", "--method", "DELETE"],
        ["api", "repos/acme/app", "--method=DELETE"], ["api", "repos/acme/app", "-XPOST"], ["api", "repos/acme/app", "-X", "post"],
        ["api", "repos/acme/app/issues", "-f", "title=x"], ["api", "repos/acme/app/issues", "-F", "title=x"],
        ["api", "repos/acme/app/issues", "--input", "-"], ["api", "repos/acme/app/issues", "--input=body.json"],
    ])
    func writesToTheRestApiAreRefused(args: [String]) {
        #expect(!allowed(args))
        #expect(!allowed(args, gist: true))
    }

    /// Every spelling `gh` (pflag) accepts for a field, a method or a body: attached values, `--name=value` and bundles.
    @Test(arguments: [
        ["api", "repos/acme/app/issues", "-ftitle=x"], ["api", "repos/acme/app/issues", "-Ftitle=x"],
        ["api", "repos/acme/app/issues", "--field=title=x"], ["api", "repos/acme/app/issues", "--raw-field=title=x"],
        ["api", "repos/acme/app", "-iXDELETE"], ["api", "repos/acme/app", "-iX", "DELETE"],
        ["api", "repos/acme/app", "--method", "GET", "--input", "body.json"],
        ["api", "repos/acme/app/pulls/1/merge", "-H", "X-HTTP-Method-Override: PUT"],
        ["api", "repos/acme/app/pulls/1/merge", "--header=x-http-method: PUT"],
    ])
    func everySpellingOfAWriteIsRefused(args: [String]) {
        #expect(!allowed(args))
        #expect(!allowed(args, gist: true))
    }

    @Test(arguments: [
        ["api", "repos/acme/app", "--unknown"], ["api", "repos/acme/app", "-z"], ["api", "repos/acme/app", "--paginate=x"],
        ["api", "repos/acme/app", "extra"], ["api", "repos/acme/app", "--", "-X", "POST"], ["api", "repos/acme/app", "--method"],
        ["api", "--paginate"],
    ])
    func unknownFlagsAndExtraArgumentsAreRefused(args: [String]) {
        #expect(!allowed(args))
    }

    @Test func harmlessFlagsInEverySpellingAreAllowed() {
        #expect(allowed(["api", "repos/acme/app/pulls", "--paginate", "--slurp", "-i", "--silent", "--jq=.[] | .number"]))
        #expect(allowed(["api", "repos/acme/app", "-H", "Accept: application/vnd.github+json", "--cache", "1h", "-q", ".name"]))
        #expect(allowed(["api", "search/issues", "-XGET", "-fq=is:pr", "--field=per_page=5"]))
    }

    @Test func fieldsWithoutAMethodBecomeAPostSoTheyAreRefused() {
        #expect(!allowed(["api", "repos/acme/app/pulls/1/reviews", "-f", "event=APPROVE"]))
    }

    @Test func explicitGetWithFieldsIsARead() {
        #expect(allowed(["api", "search/issues", "--method", "GET", "-f", "q=is:pr"]))
        #expect(allowed(["api", "repos/acme/app/pulls", "-X", "GET"]))
    }

    @Test(arguments: [
        "mutation { addComment(input:{}) { clientMutationId } }",
        "mutation($id:ID!){ mergePullRequest(input:{pullRequestId:$id}){ clientMutationId } }",
        "query { viewer { login } } mutation { x }", "MUTATION { x }", "subscription { x }", "  \n mutation M { x }",
    ])
    func graphqlMutationsAreRefused(query: String) {
        #expect(!allowed(["api", "graphql", "-f", "query=\(query)"]))
    }

    @Test func graphqlQueriesAreAllowedEvenWithMutationLikeNames() {
        #expect(allowed(["api", "graphql", "-f", "query=query { viewer { login } }"]))
        #expect(allowed(["api", "graphql", "-f", "query={ viewer { login } }"]))
        // `mutationCount` is a field name, not the keyword.
        #expect(allowed(["api", "graphql", "-f", "query=query { viewer { mutationCount } }"]))
    }

    @Test func graphqlNeedsAQueryAndNoOtherVerb() {
        #expect(!allowed(["api", "graphql"]))
        #expect(!allowed(["api", "graphql", "-f", "a=b"]))
        #expect(!allowed(["api", "graphql", "-X", "DELETE", "-f", "query=query { a }"]))
        #expect(!allowed(["api", "graphql", "--input", "q.json"]))
    }

    @Test func theGistFlagOpensOnlyTheBackupGist() {
        let flag = true
        #expect(!allowed(["api", "gists/abc", "--method", "DELETE"], gist: flag))
        #expect(!allowed(["api", "gists/abc", "--method", "PUT"], gist: flag))
        #expect(!allowed(["api", "gists/abc/comments", "--method", "POST", "-f", "body=x"], gist: flag))
        #expect(!allowed(["api", "gists", "--method", "PATCH"], gist: flag))
        #expect(!allowed(["api", "gists/abc", "--method", "POST"], gist: flag))
        #expect(!allowed(["api", "gists/a;b", "--method", "PATCH"], gist: flag))
        #expect(!allowed(["api", "repos/acme/app/issues", "--method", "POST"], gist: flag))
        #expect(!allowed(["api", "user/starred/acme/app", "--method", "PUT"], gist: flag))
    }

    @Test func theClientRefusesBeforeStartingAnyProcess() {
        #expect(throws: GitHubError.notReadOnly("só `gh api` é permitido")) {
            try GitHubClient.run("/nonexistent/gh", ["pr", "merge", "1"])
        }
        #expect(throws: GitHubError.notReadOnly("POST repos/acme/app/issues")) {
            try GitHubClient.run("/nonexistent/gh", ["api", "repos/acme/app/issues", "--method", "POST"])
        }
        // Writing a gist without saying so is refused too.
        #expect(throws: GitHubError.self) {
            try GitHubClient.run("/nonexistent/gh", ["api", "gists", "--method", "POST", "--input", "-"])
        }
    }
}
