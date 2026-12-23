import DrIslandCore
import SwiftUI

/// One row of a PR or task list at Compacto density, all in one line: state icons, a monospaced key, the title, then tags
/// and the owner at the right end. `tint` paints the row (an unseen change, a review that needs you). Normal density uses
/// `TwoLineRow`.
struct ListRow<Leading: View, Trailing: View>: View {
    let key: String?
    let title: String
    var tint: Color?
    /// A small dot before the row (the calm look's emphasis); in the calm look it replaces `tint`.
    var mark: Color?
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.listKeyCharacters) private var keyCharacters

    init(
        key: String?, title: String, tint: Color? = nil, mark: Color? = nil,
        @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing
    ) {
        self.key = key
        self.title = title
        self.tint = tint
        self.mark = mark
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: palette.quietChrome ? 6 : 8) {
            leading
            if let key {
                Text(key)
                    .font(.system(size: CGFloat(metrics.metaSize), weight: .medium, design: .monospaced))
                    .foregroundStyle(Color(palette.rowKey(tinted: tint != nil && !palette.quietChrome)))
                    .lineLimit(1)
                    .fixedSize()
                    // One width for every key in the card, so the titles start in the same column.
                    .frame(width: keyCharacters.map { max(ListKeyColumn.width(characters: $0, metrics: metrics), 1) }, alignment: .leading)
            }
            Text(title)
                .font(.system(size: CGFloat(metrics.bodySize)))
                .foregroundStyle(Color(palette.text))
                .lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            trailing
        }
        .modifier(ListRowFrame(tint: tint, mark: mark))
    }
}
