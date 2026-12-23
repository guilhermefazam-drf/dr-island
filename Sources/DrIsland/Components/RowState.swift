import SwiftUI

/// A state in the details line of a `TwoLineRow` («Em revisão», «conflitos»): coloured text, which takes less room
/// than a `Pill`.
struct RowState: View {
    let text: String
    let color: Color

    init(_ text: String, _ color: Color) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text).fontWeight(.semibold).foregroundStyle(color).lineLimit(1)
    }
}
