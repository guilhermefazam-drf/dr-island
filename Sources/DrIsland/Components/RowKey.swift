import DrIslandCore
import SwiftUI

/// A row's key («APP-512», «#1482») in the details line of a `TwoLineRow`.
struct RowKey: View {
    let key: String
    /// The row is painted: the key needs a lighter grey to stay readable.
    let tinted: Bool
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    init(_ key: String, tinted: Bool) {
        self.key = key
        self.tinted = tinted
    }

    var body: some View {
        Text(key)
            .font(.system(size: CGFloat(metrics.metaSize) - 0.5, weight: .medium, design: .monospaced))
            .foregroundStyle(Color(palette.rowKey(tinted: tinted && !palette.quietChrome)))
            .lineLimit(1)
            .fixedSize()
    }
}
