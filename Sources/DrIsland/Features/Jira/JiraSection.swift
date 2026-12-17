import DrIslandCore
import SwiftUI

/// One list of the Jira card ("As minhas tasks", "Aprovações"); nothing when it has no rows.
struct JiraSection: View {
    let title: String
    let rows: [JiraRow]
    /// Unseen changes to tag rows with (empty with row alerts off).
    let changes: [PRChange]
    /// The user's Jira name, to mark their own tasks.
    let myName: String?
    /// False inside a tabbed or single-list card, whose header already names the list.
    var showsHeader = true
    /// The blocked tasks: a red title with a warning icon.
    var isAlert = false
    /// What each row shows besides its title.
    var rowOptions: JiraRowOptions = .standard
    @Environment(\.islandPalette) private var palette
    /// "+N mais" / "mostrar menos".
    let showAll: (Bool) -> Void

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                if showsHeader {
                    ListSectionHeader(
                        title: title, color: isAlert ? Color(palette.red) : nil, icon: isAlert ? "exclamationmark.octagon.fill" : nil)
                }
                ForEach(rows) { row in
                    switch row {
                    case .task(let task):
                        JiraTaskRow(
                            task: task, change: changes.last { $0.prID == "jira-" + task.key },
                            isMine: task.assignee != nil && task.assignee == myName, options: rowOptions)
                    case .message(let text, let action): ListNote(text: text, action: action)
                    case .more(let count): ListExpander(title: "+\(count) mais") { showAll(true) }
                    case .less: ListExpander(title: "mostrar menos") { showAll(false) }
                    case .overflow(let count): ListNote(text: "+\(count) não listados", small: true)
                    }
                }
            }
        }
    }
}
