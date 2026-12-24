import DrIslandCore
import SwiftUI

/// The input and output prices of one model family, editable.
struct ModelPriceRow: View {
    let family: ModelFamily
    @Binding var pricesJSON: String

    var body: some View {
        HStack {
            Text("Preço do \(family.title)")
            Spacer()
            Text("entrada").font(.caption).foregroundStyle(.secondary)
            TextField("Entrada", value: price(\.input), format: .number).labelsHidden().frame(width: 56).multilineTextAlignment(.trailing)
            Text("saída").font(.caption).foregroundStyle(.secondary)
            TextField("Saída", value: price(\.output), format: .number).labelsHidden().frame(width: 56).multilineTextAlignment(.trailing)
        }
    }

    private func price(_ keyPath: WritableKeyPath<ModelPrice, Double>) -> Binding<Double> {
        Binding(
            get: { PriceTable.decode(pricesJSON).price(for: family)[keyPath: keyPath] },
            set: {
                var table = PriceTable.decode(pricesJSON)
                var price = table.price(for: family)
                price[keyPath: keyPath] = max(0, $0)
                table.prices[family] = price
                pricesJSON = table.encoded()
            })
    }
}
