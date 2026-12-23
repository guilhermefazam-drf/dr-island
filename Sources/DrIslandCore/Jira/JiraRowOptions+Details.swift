extension JiraRowOptions {
    /// What the second line of a two-line task row shows, in order. The icon stays before the title and the owner at
    /// the right end. Empty when there is nothing to show, so the title can sit alone in the middle of the row.
    public func details(for task: JiraTask, hasPullRequest: Bool) -> [Element] {
        let order: [Element] = [.key, .points, .pullRequest, .priority, .status]
        return order.filter { element in
            guard shows(element) else { return false }
            switch element {
            case .points: return task.storyPoints != nil
            case .pullRequest: return hasPullRequest
            case .priority: return task.priority != nil
            case .status: return !task.isBlocked  // a blocked task has the block icon instead
            case .key, .icon, .avatar: return true
            }
        }
    }
}
