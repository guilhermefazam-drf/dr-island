import DrIslandCore
import SwiftUI

/// The island's «Editar» mode: every block as a compact tile (grip, source tile, name, caption) that is dragged within
/// its column or into another one, in both styles. Each drop is saved at once through `save`. Blocks Bento shows
/// elsewhere keep their caption and can still be moved (their place counts in Camadas). Each tile's eye button hides
/// the card from the island or shows it again (turning its option back on); a hidden tile stays in its place, dimmed, so it can be brought back
/// from here (or from Settings → Cards). In Bento, the numbers on top
/// (`highlights`) are a row above the columns, dragged sideways to change their order.
struct LayoutEditor: View {
    let layout: IslandLayoutConfig
    let columnWidth: CGFloat
    let columnGap: CGFloat
    let state: (IslandBlock) -> LayoutEditing.TileState
    /// Bento's numbers for this column count, in their order; empty in Camadas.
    var highlights: [BentoLayout.KPI] = []
    var highlightEnabled: (BentoLayout.KPI) -> Bool = { _ in true }
    /// The card is off, whether its option is off or it was hidden: the eye is crossed out and brings it back.
    let isOff: (IslandBlock) -> Bool
    let toggleEye: (IslandBlock) -> Void
    let save: (IslandLayoutConfig) -> Void

    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging: IslandBlock?
    @State private var location: CGPoint = .zero
    @State private var translation: CGSize = .zero

    private static let space = "layoutEditor"

    private var columns: [[IslandBlock]] { layout.columns }
    private var tileHeight: CGFloat { CGFloat(LayoutEditing.tileHeight(metrics)) }
    private var gap: CGFloat { CGFloat(LayoutEditing.tileGap) }
    private var stride: CGFloat { columnWidth + columnGap }
    private var areaWidth: CGFloat { CGFloat(columns.count) * stride - columnGap }
    private var areaHeight: CGFloat {
        CGFloat(columns.map { LayoutEditing.columnHeight(count: $0.count, tileHeight: Double(tileHeight)) }.max() ?? 0)
    }

    /// The editor's height, matching `body`: the numbers' row (Bento), the tallest column and the hint under it.
    static func height(layout: IslandLayoutConfig, metrics m: IslandMetrics, highlights: Bool) -> CGFloat {
        let tile = LayoutEditing.tileHeight(m)
        let tallest = layout.columns.map { LayoutEditing.columnHeight(count: $0.count, tileHeight: tile) }.max() ?? 0
        let row = highlights ? tile + m.sectionSpacing : 0
        return CGFloat(row + tallest + m.sectionSpacing + m.metaSize + 6)
    }

    var body: some View {
        VStack(spacing: CGFloat(metrics.sectionSpacing)) {
            if !highlights.isEmpty {
                HighlightsEditor(kpis: highlights, width: areaWidth, enabled: highlightEnabled) { kpi, index in
                    save(layout.withKPIOrder(BentoLayout.reordering(layout.kpiOrder, subset: highlights, moving: kpi, to: index)))
                }
            }
            area
            caption(
                highlights.isEmpty
                    ? "Arrasta os cards para os mudar de sítio; o olho oculta-os ou mostra-os"
                    : "Arrasta os destaques e os cards para os mudar de sítio; o olho oculta os cards")
        }
        .frame(maxWidth: .infinity)
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary))
            .lineLimit(1).minimumScaleFactor(0.8).frame(height: CGFloat(metrics.metaSize + 6))
    }

    /// The columns, in one coordinate space so a drag can be followed across them.
    private var area: some View {
        ZStack(alignment: .topLeading) {
            HStack(alignment: .top, spacing: columnGap) {
                ForEach(Array(columns.enumerated()), id: \.offset) { index, column in
                    VStack(spacing: gap) {
                        if column.isEmpty { dropZone }
                        ForEach(column, id: \.self) { block in
                            tile(block)
                                .opacity(dragging == block ? 0.3 : 1)
                                .gesture(drag(block))
                        }
                    }
                    .frame(width: columnWidth, alignment: .top)
                }
            }
            if let target = dragging.flatMap(lineTarget) { insertionLine(target) }
            if let dragging {
                tile(dragging)
                    .scaleEffect(1.04)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
                    .offset(x: origin(of: dragging).x + translation.width, y: origin(of: dragging).y + translation.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: areaWidth, height: areaHeight, alignment: .topLeading)
        .coordinateSpace(name: Self.space)
    }

    private func tile(_ block: IslandBlock) -> some View {
        let tileState = state(block)
        let radius = min(CGFloat(metrics.cardRadius), 10)
        return HStack(spacing: 7) {
            Image(systemName: "line.3.horizontal").font(.system(size: metrics.type(10), weight: .semibold))
                .foregroundStyle(Color(palette.textTertiary))
                .opacity(tileState == .heldOutside ? 0 : 1)
            SourceTile(icon: block.icon, source: block)
            Text(block.title).font(.system(size: CGFloat(metrics.bodySize), weight: .medium)).lineLimit(1)
            Spacer(minLength: 4)
            if let text = LayoutEditing.caption(tileState, block: block) {
                Text(text).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary)).lineLimit(1)
            }
            visibilityButton(block)
        }
        .padding(.leading, 8)
        .padding(.trailing, 10)
        .frame(width: columnWidth, height: tileHeight)
        .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color(palette.surface)))
        .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color(palette.border), lineWidth: 0.5))
        .opacity(tileState == .disabled || tileState == .hidden ? 0.45 : 1)
        .contentShape(Rectangle())
    }

    /// The eye: hides the card from the island, or (crossed out, on a hidden tile) shows it again.
    private func visibilityButton(_ block: IslandBlock) -> some View {
        let hidden = isOff(block)
        let help = LayoutEditing.visibilityHelp(hidden: hidden, block: block)
        return Button {
            withAnimation(motion) { toggleEye(block) }
        } label: {
            Image(systemName: hidden ? "eye.slash" : "eye")
                .font(.system(size: metrics.type(10), weight: .semibold))
                .foregroundStyle(Color(hidden ? palette.textSecondary : palette.textTertiary))
                .frame(width: 18, height: 18)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }

    private var dropZone: some View {
        RoundedRectangle(cornerRadius: min(CGFloat(metrics.cardRadius), 10), style: .continuous)
            .strokeBorder(Color(palette.textTertiary), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            .overlay(Text("Larga aqui").font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary)))
            .frame(width: columnWidth, height: tileHeight)
    }

    private func insertionLine(_ target: (column: Int, index: Int)) -> some View {
        let y = CGFloat(target.index) * (tileHeight + gap) - gap / 2
        return Capsule().fill(Color(palette.accent))
            .frame(width: columnWidth, height: 2)
            .offset(x: CGFloat(target.column) * stride, y: y - 1)
            .allowsHitTesting(false)
    }

    /// Where a tile sits at rest, in the editor's coordinate space.
    private func origin(of block: IslandBlock) -> CGPoint {
        for (index, column) in columns.enumerated() {
            if let row = column.firstIndex(of: block) { return CGPoint(x: CGFloat(index) * stride, y: CGFloat(row) * (tileHeight + gap)) }
        }
        return .zero
    }

    /// The column under the pointer (a drop in the gap between two goes to the nearer one) and the place in it,
    /// counted with the dragged tile still in its column; nil outside every column, which puts the tile back.
    private func target(at point: CGPoint) -> (column: Int, index: Int)? {
        guard point.x >= -columnGap / 2, point.x <= areaWidth + columnGap / 2,
            point.y >= -tileHeight, point.y <= areaHeight + tileHeight
        else { return nil }
        let column = min(max(Int((point.x + columnGap / 2) / stride), 0), columns.count - 1)
        return (column, LayoutEditing.dropIndex(y: Double(point.y), tileHeight: Double(tileHeight), count: columns[column].count))
    }

    /// The slot the block lands in once taken out of its column; nil when dropping there would change nothing
    /// (its own place, just above or below itself).
    private func landing(_ block: IslandBlock, at target: (column: Int, index: Int)?) -> (column: Int, index: Int)? {
        guard let target, let index = LayoutEditing.landing(index: target.index, own: columns[target.column].firstIndex(of: block))
        else { return nil }
        return (target.column, index)
    }

    /// The insertion line's slot: hidden where a drop would change nothing.
    private func lineTarget(_ block: IslandBlock) -> (column: Int, index: Int)? {
        let raw = target(at: location)
        return landing(block, at: raw) == nil ? nil : raw
    }

    private var motion: Animation? { reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.85) }

    private func drag(_ block: IslandBlock) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .onChanged { value in
                dragging = block
                location = value.location
                translation = value.translation
            }
            .onEnded { value in
                if let slot = landing(block, at: target(at: value.location)), case let updated = moved(block, to: slot), updated != layout {
                    // The other tiles glide to their new places while the floating copy gives way to the real one.
                    withAnimation(motion) { save(updated) }
                    dragging = nil
                    translation = .zero
                } else if let motion {
                    // Nothing changes: the floating tile flies back to its place before it goes.
                    withAnimation(motion, completionCriteria: .logicallyComplete) {
                        translation = .zero
                    } completion: {
                        if translation == .zero { dragging = nil }
                    }
                } else {
                    dragging = nil
                    translation = .zero
                }
            }
    }

    private func moved(_ block: IslandBlock, to slot: (column: Int, index: Int)) -> IslandLayoutConfig {
        layout.inserting(block, column: slot.column, at: slot.index)
    }
}
