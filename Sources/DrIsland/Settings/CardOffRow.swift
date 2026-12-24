import DrIslandCore
import SwiftUI

/// On the page of a card that is off: says so, with the button that turns it on. Nothing while the card is on.
struct CardOffRow: View {
    let block: IslandBlock
    private var cards = CardSwitches()

    init(_ block: IslandBlock) { self.block = block }

    var body: some View {
        if !cards.current(block).isOn {
            HStack(spacing: 10) {
                Label("O card «\(block.title)» está desligado", systemImage: "eye.slash").foregroundStyle(.secondary)
                Spacer()
                Button("Ligar") { cards.set(block, on: true) }
            }
        }
    }
}
