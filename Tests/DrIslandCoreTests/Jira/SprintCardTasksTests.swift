import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintCardTasksTests {
    private func task(_ key: String, _ category: JiraTask.Category = .inProgress, sprints: [Int] = []) -> JiraTask {
        JiraTask(
            key: key, summary: key, status: "Estado", category: category, priority: nil,
            url: URL(string: "https://exemplo.atlassian.net/browse/\(key)")!, sprintIDs: sprints)
    }
    private func keys(_ tasks: [JiraTask]) -> [String] { tasks.map(\.key) }

    @Test func leavesOutTheTasksTheSprintCardLists() {
        let card = SprintCardTasks(sprintTasks: [task("APP-1", sprints: [24]), task("APP-9", sprints: [24])], shownSprints: [24])
        #expect(keys(card.outside([task("APP-1", sprints: [24]), task("APP-2"), task("APP-3", sprints: [25])])) == ["APP-2", "APP-3"])
    }

    @Test func keepsEverythingWhenTheSprintCardIsNotShown() {
        let card = SprintCardTasks(sprintTasks: [task("APP-1", sprints: [24])], shownSprints: [])
        #expect(keys(card.outside([task("APP-1", sprints: [24])])) == ["APP-1"])
    }

    @Test func keepsASprintTaskTheCardDidNotGetToRead() {
        // The sprint's own reading failed: the task says it is in the sprint, but no card would list it.
        let card = SprintCardTasks(sprintTasks: [], shownSprints: [24])
        #expect(keys(card.outside([task("APP-1", sprints: [24])])) == ["APP-1"])
    }

    @Test func keepsATaskTheCardDropsAsDone() {
        let card = SprintCardTasks(sprintTasks: [task("APP-1", .done, sprints: [24])], shownSprints: [24])
        #expect(keys(card.outside([task("APP-1", sprints: [24])])) == ["APP-1"])
    }

    @Test func keepsATaskOfASprintTheCardDoesNotShow() {
        let card = SprintCardTasks(sprintTasks: [task("APP-1", sprints: [25])], shownSprints: [24])
        #expect(keys(card.outside([task("APP-1", sprints: [25])])) == ["APP-1"])
    }
}
