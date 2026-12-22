/// Whether anything in the island uses the Jira readings, so they can stop while nothing does. Jira feeds the Jira,
/// Sprint and Backlog cards, the Bento numbers, the PR approval bar (`2nd_review` label on the task) and the Jira
/// alerts; with all of those hidden or off, reading Jira only spends requests. (GitHub and Claude are always read:
/// their alerts, such as a review request or a failed CI, cannot be switched off, and the closed island shows Claude.)
public enum JiraDemand {
    /// `hidden`: the blocks hidden in the layout, plus the cards switched off in Settings (Sprint, Backlog).
    public static func isNeeded(alerts: Bool, style: IslandStyle, hidden: Set<IslandBlock>) -> Bool {
        if alerts || style == .bento { return true }
        return !Set<IslandBlock>([.jira, .sprint, .backlog, .pullRequests]).isSubset(of: hidden)
    }
}
