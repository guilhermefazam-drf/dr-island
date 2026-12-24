/// The tasks the Sprint card lists, so the Jira card can leave them out instead of showing the same rows twice.
/// It goes by what the card really read and shows, not by the sprint each task says it is in: a task no card would list
/// stays in the Jira card.
public struct SprintCardTasks: Sendable {
    private let keys: Set<String>

    /// `shownSprints` is empty when the Sprint card is switched off or hidden.
    public init(sprintTasks: [JiraTask], shownSprints: Set<Int>) {
        let listed = sprintTasks.filter { $0.category != .done && !shownSprints.isDisjoint(with: $0.sprintIDs) }
        keys = Set(listed.map(\.key))
    }

    /// `tasks` without the ones the Sprint card lists.
    public func outside(_ tasks: [JiraTask]) -> [JiraTask] { tasks.filter { !keys.contains($0.key) } }
}
