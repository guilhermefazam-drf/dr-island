import DrIslandCore
import SwiftUI

/// A list's title over its rows, as used by the PR and Jira cards.
struct ListSectionHeader: View {
    let title: String
    /// A list that needs attention (the blocked tasks) gets its title and an icon in this colour.
    var color: Color? = nil
    var icon: String? = nil
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 4) {
            if let icon { Image(systemName: icon) }
            Text(title)
        }
        .font(color == nil ? metrics.caption : metrics.caption.weight(.semibold)).foregroundStyle(color ?? Color(palette.textSecondary))
        .frame(height: CGFloat(metrics.listHeader), alignment: .bottom)
        .padding(.bottom, 2)
    }
}
