import DrIslandCore
import SwiftUI

/// A task's status as its initials, on its own row and on its PR's; the whole name is in the tip.
struct TaskStatusBadge: View {
    let task: JiraTask
    @Environment(\.islandPalette) private var palette

    var body: some View {
        RowBadge(StatusInitials.text(task.status), color).islandTip("Estado: " + task.status)
    }

    /// By workflow category: in progress in the accent (the calm look's info colour is grey), done in green, the rest
    /// neutral; red when blocked.
    private var color: Color {
        if task.isBlocked { return Color(palette.red) }
        return switch task.category {
        case .inProgress: Color(palette.accent)
        case .done: Color(palette.green)
        default: Color(palette.neutral)
        }
    }
}
