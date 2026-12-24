import DrIslandCore
import SwiftUI

/// What every PR or task row has around its content: the density's height, the calm look's dot
/// and the tint.
struct ListRowFrame: ViewModifier {
    let tint: Color?
    let mark: Color?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    func body(content: Content) -> some View {
        content
            // Air between the calm look's dot and the row; on every row, marked or not, so the titles stay in line.
            .padding(.leading, palette.quietChrome ? 5 : 0)
            .frame(height: CGFloat(metrics.rowHeight))
            // The calm look's dot sits in the card's own side padding.
            .overlay(alignment: .leading) {
                if palette.quietChrome {
                    Circle().fill(mark ?? .clear).frame(width: 5, height: 5).offset(x: -6).accessibilityHidden(true)
                }
            }
            .background {
                // Inset 1 pt top and bottom: two tinted rows in a row keep a 2 pt gap instead of merging into one block,
                // and the row's height (which the card sizes count on) does not change.
                if let tint, !palette.quietChrome {
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(tint).padding(.horizontal, -6).padding(.vertical, 1)
                }
            }
            .contentShape(Rectangle())
    }
}
