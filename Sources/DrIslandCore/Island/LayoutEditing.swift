import Foundation

/// Geometry and rules of the island's «Editar» mode, where every block is a compact tile that can be dragged within
/// and between columns. Free of UI so it can be tested.
public enum LayoutEditing {
    /// How a tile is drawn in the editor, and which caption it carries.
    public enum TileState: Equatable, Sendable {
        case normal
        /// On, but with nothing to show right now (so the island leaves it out).
        case empty
        /// Turned off in Settings.
        case disabled
        /// Hidden by the user (eye button or Settings → Layout): kept in its place but left out of the island.
        case hidden
        /// Bento shows it elsewhere (numbers, dock or events strip); its place only counts in Camadas.
        case heldOutside
    }

    /// Space between two tiles in a column (pt).
    public static let tileGap: Double = 6

    /// A tile's height: 30 pt in Normal, 24 pt in Compacto.
    public static func tileHeight(_ m: IslandMetrics) -> Double { m.tile + 6 }

    /// A column of `count` tiles; an empty one is one tile tall, for its «Larga aqui» zone.
    public static func columnHeight(count: Int, tileHeight: Double) -> Double {
        count == 0 ? tileHeight : Double(count) * tileHeight + Double(count - 1) * tileGap
    }

    /// Where a tile dropped at `y` (from the column's top) goes in a column of `count` tiles, not counting the dragged
    /// one: before the first tile whose midpoint is below the pointer.
    public static func dropIndex(y: Double, tileHeight: Double, count: Int) -> Int {
        let raw = ((y - tileHeight / 2) / (tileHeight + tileGap)).rounded(.up)
        return min(max(Int(raw), 0), count)
    }

    /// The place a dropped tile ends up in once taken out of its column, from `dropIndex` (counted with the tile still
    /// there) and the tile's own index in that column (nil for another column). Nil when the drop changes nothing:
    /// just above or just below itself.
    public static func landing(index: Int, own: Int?) -> Int? {
        guard let own else { return index }
        if index == own || index == own + 1 { return nil }
        return index > own ? index - 1 : index
    }

    /// Hidden wins: it is the user's own choice for this card, whatever the source or the style does.
    public static func tileState(enabled: Bool, shown: Bool, heldOutside: Bool, hidden: Bool = false) -> TileState {
        if hidden { return .hidden }
        if heldOutside { return .heldOutside }
        if !enabled { return .disabled }
        return shown ? .normal : .empty
    }

    public static func caption(_ state: TileState, block: IslandBlock) -> String? {
        switch state {
        case .normal: return nil
        case .empty: return "vazio"
        case .disabled: return "desligado"
        case .hidden: return "oculto"
        case .heldOutside:
            switch block {
            case .music: return "no rodapé"
            case .alerts: return "na faixa de eventos"
            default: return "na faixa de números"
            }
        }
    }

    /// The eye button's help text on a tile.
    public static func visibilityHelp(hidden: Bool, block: IslandBlock) -> String {
        hidden ? "Mostrar «\(block.title)» na ilha" : "Ocultar «\(block.title)» da ilha"
    }
}
