import DrIslandCore
import SwiftUI

/// The one switch per card, over the saved options and the saved layout: used by «Cards» and by the pages of the cards
/// that can be off.
struct CardSwitches: DynamicProperty {
    private var options = CardOptions()
    @AppStorage(SettingsKey.islandLayout) private var json = IslandLayoutConfig.vertical.encoded()
    @AppStorage(SettingsKey.islandStyle) private var style = IslandStyle.camadas.rawValue

    var layout: IslandLayoutConfig { IslandLayoutConfig.decode(json) }
    func save(_ layout: IslandLayoutConfig) { json = layout.encoded() }

    /// Bento shows this card in the numbers on top or in the footer, not in the columns.
    func isHeldOutside(_ block: IslandBlock) -> Bool {
        IslandStyle(stored: style) == .bento && BentoLayout.isHeldOutside(block, columns: layout.columnCount)
    }

    func current(_ block: IslandBlock) -> CardSwitch {
        CardSwitch(option: options.value(block), hidden: layout.isHidden(block), heldOutside: isHeldOutside(block))
    }

    func set(_ block: IslandBlock, on: Bool) {
        let next = current(block).turned(on: on)
        if let option = next.option, option != options.value(block) { options.set(block, option) }
        if next.hidden != layout.isHidden(block) { save(layout.setting(block, hidden: next.hidden)) }
    }

    func binding(_ block: IslandBlock) -> Binding<Bool> {
        Binding(get: { current(block).isOn }, set: { set(block, on: $0) })
    }
}
