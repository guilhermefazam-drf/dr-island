import AppKit
import DrIslandCore
import SwiftUI

/// A short value in a row («5» story points, «IR» for «In Review»): bold text on a filled chip in every theme, unlike
/// `Pill`, which loses its fill in the calm look.
struct RowBadge: View {
    let text: String
    let color: Color
    /// A fixed width, for badges in a column; nil fits the text.
    var width: CGFloat?
    @Environment(\.islandMetrics) private var metrics

    init(_ text: String, _ color: Color, width: CGFloat? = nil) {
        self.text = text
        self.color = color
        self.width = width
    }

    var body: some View {
        Text(text)
            .font(.system(size: CGFloat(metrics.metaSize) - 0.5, weight: .bold).monospacedDigit())
            .foregroundStyle(color)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, Self.sidePadding)
            .frame(width: width, height: metrics.room(14))
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(color.opacity(0.2)))
    }

    private static let sidePadding: CGFloat = 4

    /// How wide the badge is with `text`, in the body's font.
    static func width(_ text: String, metrics: IslandMetrics) -> CGFloat {
        let font = NSFont.monospacedDigitSystemFont(ofSize: CGFloat(metrics.metaSize) - 0.5, weight: .bold)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width) + 2 * sidePadding
    }
}
