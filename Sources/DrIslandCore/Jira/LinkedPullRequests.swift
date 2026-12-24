import Foundation

/// The PRs of a Jira task, matched by the task's key in the PR's title (the team writes `TEP-1234 - …`).
public enum LinkedPullRequests {
    /// Jira key → the open PRs (the user's and those they review) whose title names it, in the order given.
    public static func index(_ prs: [PullRequest]) -> [String: [PullRequest]] {
        var result: [String: [PullRequest]] = [:]
        var seen = Set<String>()
        for pr in prs where seen.insert(pr.id).inserted {
            for key in JiraKeys.extract(from: pr.title) { result[key, default: []].append(pr) }
        }
        return result
    }

    /// Where a PR stands, in words, for the task row's tip and VoiceOver.
    public enum State: Sendable {
        case ciFailed, changesRequested, ciRunning, waiting, approved

        public init(_ pr: PullRequest) {
            if pr.ci == .failing {
                self = .ciFailed
            } else if pr.teamReview == .changesRequested {
                self = .changesRequested
            } else if pr.teamReview == .approved {
                self = .approved
            } else if pr.ci == .pending {
                self = .ciRunning
            } else {
                self = .waiting
            }
        }

        public var label: String {
            switch self {
            case .ciFailed: "CI falhou"
            case .changesRequested: "alterações pedidas"
            case .ciRunning: "CI a correr"
            case .waiting: "à espera de review"
            case .approved: "aprovado, falta merge"
            }
        }

        /// Only what the review says (nil when the state is the CI's).
        public var reviewLabel: String? {
            switch self {
            case .ciFailed, .ciRunning: nil
            case .changesRequested, .waiting, .approved: label
            }
        }
    }
}
