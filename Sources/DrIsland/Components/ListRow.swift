import DrIslandCore
import SwiftUI

/// One row of a PR or task list, all in one line: an icon, the monospaced key, short marks about it, the title, then tags
/// and the owner at the right end. The key matters more than the title, so it is the brighter of the two and the title
/// gets the room the rest leaves. `tint` paints the row (an unseen change, a review that needs you).
struct ListRow<Leading: View, AfterKey: View, Trailing: View>: View {
    let key: String?
    let title: String
    /// Between the key, what follows it and the title.
    var keySpacing: CGFloat = 6
    var tint: Color?
    /// A small dot before the row (the calm look's emphasis); in the calm look it replaces `tint`.
    var mark: Color?
    @ViewBuilder var leading: Leading
    @ViewBuilder var afterKey: AfterKey
    @ViewBuilder var trailing: Trailing
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.listKeyCharacters) private var keyCharacters

    var body: some View {
        HStack(spacing: palette.quietChrome ? 6 : 8) {
            leading
            HStack(spacing: keySpacing) {
                if let key { keyText(key) }
                afterKey
                Text(title)
                    .font(.system(size: CGFloat(metrics.bodySize)))
                    .foregroundStyle(Color(palette.textSecondary))
                    .lineLimit(1).truncationMode(.tail)
            }
            Spacer(minLength: 4)
            trailing
        }
        .modifier(ListRowFrame(tint: tint, mark: mark))
    }

    private func keyText(_ key: String) -> some View {
        Text(key)
            .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold, design: .monospaced))
            .foregroundStyle(Color(palette.text))
            .lineLimit(1)
            .fixedSize()
            // One width for every key in the card, so the titles start in the same column.
            .frame(width: keyCharacters.map { max(ListKeyColumn.width(characters: $0, metrics: metrics), 1) }, alignment: .leading)
    }
}
