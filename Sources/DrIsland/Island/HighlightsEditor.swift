import DrIslandCore
import SwiftUI

/// Bento's numbers in the «Editar» mode: one row of chips, dragged sideways to change their order. Each drop is saved
/// at once through `save`, with the moved number and its new index among `kpis`.
struct HighlightsEditor: View {
    let kpis: [BentoLayout.KPI]
    let width: CGFloat
    let enabled: (BentoLayout.KPI) -> Bool
    let save: (BentoLayout.KPI, Int) -> Void

    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging: BentoLayout.KPI?
    @State private var location: CGPoint = .zero
    @State private var translation: CGSize = .zero

    private static let space = "highlightsEditor"

    private var height: CGFloat { CGFloat(LayoutEditing.tileHeight(metrics)) }
    private var gap: CGFloat { CGFloat(LayoutEditing.tileGap) }
    private var chipWidth: CGFloat {
        guard !kpis.isEmpty else { return 0 }
        return (width - CGFloat(kpis.count - 1) * gap) / CGFloat(kpis.count)
    }
    private var stride: CGFloat { chipWidth + gap }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: gap) {
                ForEach(kpis, id: \.self) { kpi in
                    chip(kpi).opacity(dragging == kpi ? 0.3 : 1).gesture(drag(kpi))
                }
            }
            if let dragging, let index = slot(dragging) { insertionLine(index) }
            if let dragging {
                chip(dragging)
                    .scaleEffect(1.04)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
                    .offset(x: origin(of: dragging) + translation.width, y: translation.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .coordinateSpace(name: Self.space)
    }

    private func chip(_ kpi: BentoLayout.KPI) -> some View {
        let radius = min(CGFloat(metrics.cardRadius), 10)
        return HStack(spacing: 6) {
            SourceTile(icon: kpi.icon, source: kpi.block)
            Text(kpi.title).font(.system(size: CGFloat(metrics.bodySize), weight: .semibold)).lineLimit(1)
        }
        .padding(.horizontal, 6)
        .frame(width: chipWidth, height: height)
        .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color(palette.accent).opacity(0.12)))
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color(palette.accent).opacity(0.45), lineWidth: 0.5)
        )
        .opacity(enabled(kpi) ? 1 : 0.45)
        .contentShape(Rectangle())
        .islandTip(enabled(kpi) ? "Arrasta para mudar a ordem" : "Desligado: não aparece na ilha", reads: .hint)
    }

    private func insertionLine(_ index: Int) -> some View {
        Capsule().fill(Color(palette.accent))
            .frame(width: 2, height: height)
            .offset(x: CGFloat(index) * stride - gap / 2 - 1)
            .allowsHitTesting(false)
    }

    private func origin(of kpi: BentoLayout.KPI) -> CGFloat { CGFloat(kpis.firstIndex(of: kpi) ?? 0) * stride }

    /// The slot under the pointer, counted with the dragged chip still in the row; nil outside the row.
    private func target(at point: CGPoint) -> Int? {
        guard point.x >= -gap, point.x <= width + gap, point.y >= -height, point.y <= 2 * height else { return nil }
        return LayoutEditing.dropIndex(y: Double(point.x), tileHeight: Double(chipWidth), count: kpis.count)
    }

    /// The insertion line's slot: hidden where a drop would change nothing.
    private func slot(_ kpi: BentoLayout.KPI) -> Int? {
        guard let raw = target(at: location), LayoutEditing.landing(index: raw, own: kpis.firstIndex(of: kpi)) != nil else { return nil }
        return raw
    }

    private var motion: Animation? { reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.85) }

    private func drag(_ kpi: BentoLayout.KPI) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
            .onChanged { value in
                dragging = kpi
                location = value.location
                translation = value.translation
            }
            .onEnded { value in
                if let raw = target(at: value.location), let index = LayoutEditing.landing(index: raw, own: kpis.firstIndex(of: kpi)) {
                    withAnimation(motion) { save(kpi, index) }
                    dragging = nil
                    translation = .zero
                } else if let motion {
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
}
