import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JiraTaskSortTests {
    private func t(
        _ key: String, priority: String? = nil, status: String = "To Do", _ category: JiraTask.Category = .todo,
        labels: [String] = [], updated: TimeInterval? = nil, rank: String? = nil
    ) -> JiraTask {
        JiraTask(
            key: key, summary: key, status: status, category: category, priority: priority,
            url: URL(string: "https://x.test/browse/\(key)")!, labels: labels,
            updated: updated.map { Date(timeIntervalSince1970: $0) }, rank: rank)
    }

    @Test func priorityGoesFromHighestToLowestThenNewest() {
        let tasks = [
            t("A", priority: "Low"), t("B", priority: "Highest"), t("C", priority: "Medium", updated: 1),
            t("D", priority: "Medium", updated: 5), t("E", priority: nil), t("F", priority: "Lowest"), t("G", priority: "High"),
        ]
        #expect(JiraOrder.sorted(tasks).map(\.key) == ["B", "G", "D", "C", "E", "A", "F"])
    }

    @Test func priorityNamesAreToleratedInEveryScheme() {
        #expect(JiraTaskSort.priorityRank("Blocker") < JiraTaskSort.priorityRank("Critical"))
        #expect(JiraTaskSort.priorityRank("Muito Alta") == JiraTaskSort.priorityRank("highest"))
        #expect(JiraTaskSort.priorityRank("Média") == JiraTaskSort.priorityRank(nil))
        #expect(JiraTaskSort.priorityRank("baixa") == JiraTaskSort.priorityRank("Minor"))
        #expect(JiraTaskSort.priorityRank("Trivial") > JiraTaskSort.priorityRank("Low"))
    }

    @Test func sprintGoalStaysOnTopUnlessTurnedOff() {
        let tasks = [t("A", priority: "Highest"), t("B", priority: "Low", labels: ["Sprint_Goal"])]
        #expect(JiraOrder.sorted(tasks).map(\.key) == ["B", "A"])
        #expect(JiraOrder.sorted(tasks, sprintGoalFirst: false).map(\.key) == ["A", "B"])
    }

    @Test func boardFollowsTheRankWithUnrankedLast() {
        let tasks = [t("A"), t("B", rank: "0|i0002:"), t("C", rank: "0|i0001:")]
        #expect(JiraOrder.sorted(tasks, by: .board).map(\.key) == ["C", "B", "A"])
    }

    @Test func statusPutsWorkInHandThenToDoThenWaitingOnOthers() {
        let tasks = [
            t("A", status: "Code Review", .inProgress), t("B", priority: "Low"), t("C", status: "Em curso", .inProgress),
            t("D", priority: "High"), t("E", status: "Em teste", .inProgress),
        ]
        #expect(JiraOrder.sorted(tasks, by: .status).map(\.key) == ["C", "D", "B", "A", "E"])
    }

    @Test func updatedPutsTheNewestFirst() {
        let tasks = [t("A", updated: 1), t("B"), t("C", updated: 9)]
        #expect(JiraOrder.sorted(tasks, by: .updated).map(\.key) == ["C", "A", "B"])
    }

    @Test func storedValuesFallBackToPriority() {
        #expect(JiraTaskSort(stored: nil) == .priority)
        #expect(JiraTaskSort(stored: "nonsense") == .priority)
        #expect(JiraTaskSort(stored: "board") == .board)
    }

    @Test func rankFieldIsFoundBySchemaOrName() {
        let bySchema = Data(
            #"[{"id":"customfield_10019","name":"Rank","custom":true,"schema":{"custom":"com.pyxis.greenhopper.jira:gh-lexo-rank"}}]"#.utf8)
        let byName = Data(#"[{"id":"customfield_1","name":"Rank","custom":true,"schema":{}}]"#.utf8)
        #expect(SprintParser.rankFieldID(bySchema) == "customfield_10019")
        #expect(SprintParser.rankFieldID(byName) == "customfield_1")
        #expect(SprintParser.rankFieldID(Data("[]".utf8)) == nil)
    }

    @Test func tasksCarryTheirUpdateAndRank() throws {
        let json =
            #"{"issues":[{"key":"A-1","fields":{"summary":"s","updated":"2026-10-12T09:00:00.000+0100","customfield_10019":"0|i0001:"}}]}"#
        let task = try #require(
            try JiraParser.parseTasks(Data(json.utf8), site: URL(string: "https://x.test")!, rankField: "customfield_10019").first)
        #expect(task.rank == "0|i0001:")
        #expect(task.updated != nil)
    }
}
