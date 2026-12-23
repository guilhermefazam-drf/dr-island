import DrIslandCore
import SwiftUI

/// One row of a PR or task list at Normal density: an icon, the title with the whole width to itself, and under it a
/// smaller line with the key and the details; the owner at the right end. Compacto uses `ListRow`, all in one line.
struct TwoLineRow<Icon: View, Details: View, Trailing: View>: View {
    let title: String
    var tint: Color?
    /// A small dot before the row (the calm look's emphasis); in the calm look it replaces `tint`.
    var mark: Color?
    /// False when the details line would be empty: the title then sits in the middle of the row.
    var showsDetails = true
    @ViewBuilder var icon: Icon
    @ViewBuilder var details: Details
    @ViewBuilder var trailing: Trailing
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 8) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: CGFloat(metrics.bodySize)))
                    .foregroundStyle(Color(palette.text))
                    .lineLimit(1).truncationMode(.tail)
                if showsDetails {
                    HStack(spacing: 8) { details }
                        .font(.system(size: CGFloat(metrics.metaSize) - 0.5))
                        .frame(height: 15)  // one height whatever the icons in it, so the titles stay in line
                }
            }
            Spacer(minLength: 4)
            trailing
        }
        .modifier(ListRowFrame(tint: tint, mark: mark))
    }
}
