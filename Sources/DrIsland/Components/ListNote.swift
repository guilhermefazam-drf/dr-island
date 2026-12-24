import DrIslandCore
import SwiftUI

/// A row that only says something: "A carregar…", "Sem PRs abertos", "+3 não listados". With an action (a setup or
/// error message) it is a link: it opens the settings page or copies the command that fixes it.
struct ListNote: View {
    let text: String
    var small = false
    var action: NoteAction? = nil
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @State private var copied = false

    var body: some View {
        if let action {
            Button {
                action.perform()
                if case .copy = action { flashCopied() }
            } label: {
                HStack(spacing: 4) {
                    label(copied ? "Copiado" : text, color: Color(palette.accent))
                    Image(systemName: icon(action)).font(.system(size: metrics.type(9), weight: .semibold)).foregroundStyle(
                        Color(palette.accent))
                }
                .frame(height: CGFloat(metrics.rowHeight), alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .pointingHandCursor()
            .islandTip(action.hint, reads: .hint)
        } else {
            label(text, color: Color(palette.textSecondary))
                .frame(height: CGFloat(metrics.rowHeight), alignment: .leading)
        }
    }

    private func label(_ text: String, color: Color) -> some View {
        Text(text).font(small ? metrics.caption2 : metrics.caption).foregroundStyle(color)
    }

    private func icon(_ action: NoteAction) -> String {
        if case .copy = action { return copied ? "checkmark" : "doc.on.doc" }
        return "arrow.up.forward"
    }

    private func flashCopied() {
        copied = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}
