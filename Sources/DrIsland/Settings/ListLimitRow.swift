import DrIslandCore
import SwiftUI

/// How many items a list may have (`ListLimit`): a number to type, with a stepper.
struct ListLimitRow: View {
    let title: String
    let detail: String
    @Binding var limit: Int

    var body: some View {
        LabeledContent {
            HStack(spacing: 6) {
                TextField("", value: clamped, format: .number).labelsHidden()
                    .multilineTextAlignment(.trailing).frame(width: 48)
                Stepper("", value: clamped, in: ListLimit.range).labelsHidden()
            }
        } label: {
            Text(title)
            Text(detail)
        }
    }

    private var clamped: Binding<Int> {
        Binding(get: { ListLimit.clamped(limit) }, set: { limit = ListLimit.clamped($0) })
    }
}
