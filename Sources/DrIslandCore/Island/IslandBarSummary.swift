import Foundation

/// One piece of the bar shown when the island sits off-centre.
public enum IslandBarPart: Equatable, Sendable {
    case claude(percent: Int)
    case pullRequests(count: Int, attention: PullRequest.Attention)
    case jira(tasks: Int, approvals: Int)
    case focus(remaining: TimeInterval)
    case music(title: String)
}

/// What the bar shows, in order: Claude · PRs · Jira · focus or music. Anything without data is left out.
public enum IslandBarSummary {
    /// - Parameters:
    ///   - claudeFraction: the 5-hour session used, nil before the first reading.
    ///   - jira: nil while Jira is not set up.
    ///   - focusRemaining: only while the focus timer runs; it then takes the music's place.
    public static func parts(
        claudeFraction: Double?, prCount: Int, prAttention: PullRequest.Attention,
        jira: (tasks: Int, approvals: Int)?, focusRemaining: TimeInterval?, nowPlaying: String?
    ) -> [IslandBarPart] {
        var parts: [IslandBarPart] = []
        if let claudeFraction { parts.append(.claude(percent: Int((min(max(claudeFraction, 0), 1) * 100).rounded()))) }
        if prCount > 0 || prAttention != .none { parts.append(.pullRequests(count: prCount, attention: prAttention)) }
        if let jira, jira.tasks + jira.approvals > 0 { parts.append(.jira(tasks: jira.tasks, approvals: jira.approvals)) }
        if let focusRemaining {
            parts.append(.focus(remaining: focusRemaining))
        } else if let nowPlaying, !nowPlaying.isEmpty {
            parts.append(.music(title: nowPlaying))
        }
        return parts
    }
}
