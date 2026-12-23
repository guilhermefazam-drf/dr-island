import Foundation

extension JiraTask {
    /// The whole row for VoiceOver: what needs attention first, then which task it is, then its details and PRs.
    public func spoken(change: PRChange?, linked: [PullRequest]) -> String {
        var parts: [String?] = [change.map { $0.kind == .jiraStatus ? "novo estado" : $0.label }]
        if isBlocked { parts.append("Bloqueada") } else if isSprintGoal { parts.append("Sprint goal") }
        parts += [key, summary, issueType, status]
        parts.append(priority.map { "prioridade \($0)" })
        parts.append(storyPoints.map(StoryPointsLabel.text))
        parts += linked.map { "PR \($0.number): \(LinkedPullRequests.State($0).label)" }
        parts.append(assignee.map { "de \($0)" })
        return parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}
