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

    /// Where a PR stands, as the task row colours it.
    public enum State: Int, Comparable, Sendable {
        // The order is the severity: a task with several PRs shows the worst.
        case ciFailed, changesRequested, ciRunning, waiting, approved

        public static func < (a: State, b: State) -> Bool { a.rawValue < b.rawValue }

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
    }

    /// The worst state among a task's PRs (nil without PRs).
    public static func state(of prs: [PullRequest]) -> State? { prs.map(State.init).min() }
}
