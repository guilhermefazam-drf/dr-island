/// How a PR's checks stand, CI and CodeRabbit together: the colour of its rabbit in the PR card and of its number on the
/// Jira task, so both always agree.
public enum PullRequestChecks: Int, Comparable, Sendable {
    // The order is the severity: a task with several PRs shows the worst.
    case failing, running, unknown, passing

    public static func < (a: PullRequestChecks, b: PullRequestChecks) -> Bool { a.rawValue < b.rawValue }

    /// CodeRabbit's rejection or open comments count as failing, whatever the CI says.
    public init(_ pr: PullRequest) {
        if pr.codeRabbitFlagged {
            self = .failing
        } else {
            switch pr.ci {
            case .failing: self = .failing
            case .pending: self = .running
            case .none: self = .unknown
            case .passing: self = .passing
            }
        }
    }

    /// The worst among a task's PRs (nil without PRs).
    public static func worst(of prs: [PullRequest]) -> PullRequestChecks? { prs.map(PullRequestChecks.init).min() }
}
