import DrIslandCore
import SwiftUI

/// One of Bento's big numbers: the source and its name, the number with its unit, one line of detail and a small
/// gauge. At Compacto only the tile and the number remain, on one line.
struct KPITile: View {
    enum Gauge {
        case none
        case bar(Double, Color)
        /// Proportional segments (e.g. the user's PRs and those to review).
        case stack([(Double, Color)])
        /// Rounds of the focus timer.
        case dots(total: Int, done: Int, Color)
    }

    /// A second, smaller figure on the right of the number (e.g. the Claude week next to the session).
    struct Aside {
        let label: String
        let value: String
        var color: Color?
    }

    /// A small round button in the tile's header (e.g. the focus timer's pause, restart and stop).
    struct Control: Identifiable {
        let symbol: String
        let help: String
        var filled = false
        var enabled = true
        let action: () -> Void
        var id: String { symbol }
    }

    struct Model: Identifiable {
        let id: String
        let title: String
        let icon: String
        let source: IslandBlock
        let value: String
        var unit: String?
        var detail: String
        var gauge: Gauge = .none
        var valueColor: Color?
        var aside: Aside?
        /// Keeps the title at Compacto (the «Gestão» numbers mean nothing without it).
        var titleInCompact = false
        var tip: String?
        var action: (() -> Void)?
        var controls: [Control] = []
    }

    let model: Model
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    nonisolated private static func valueSize(_ m: IslandMetrics) -> CGFloat { m.room(26) }
    nonisolated private static func detailHeight(_ m: IslandMetrics) -> CGFloat { m.room(14) }

    /// The tile's content height (inside the card's padding).
    nonisolated static func contentHeight(_ m: IslandMetrics) -> CGFloat {
        m.rowHasMeta ? CGFloat(m.tile) + 8 + valueSize(m) + 4 + detailHeight(m) + 8 + 5 : CGFloat(m.tile)
    }

    var body: some View {
        Group {
            if metrics.rowHasMeta { regular } else { compact }
        }
        .frame(height: Self.contentHeight(metrics), alignment: .top)
        .frame(maxWidth: .infinity, alignment: .leading)
        .blockCard()
        .contentShape(Rectangle())
        .onTapGesture { model.action?() }
        // Combined before the tip: after it, every text of the tile would bring its own copy of the hint.
        .accessibilityElement(children: .combine)
        .islandTip(model.tip ?? "", reads: .hint)
    }

    private var regular: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                SourceTile(icon: model.icon, source: model.source)
                let title = Text(model.title).font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                    .foregroundStyle(Color(palette.textSecondary)).lineLimit(1)
                if model.controls.isEmpty {
                    title
                } else {
                    // Beside the buttons of a narrow tile it is the whole title or none: the icon already says it.
                    ViewThatFits(in: .horizontal) {
                        title.fixedSize()
                        Color.clear.frame(width: 0, height: 0)
                    }
                }
                Spacer(minLength: 4)
                controls
            }
            .frame(height: CGFloat(metrics.tile))
            Spacer().frame(height: 8)
            HStack(alignment: .bottom, spacing: 8) {
                number(size: Self.valueSize(metrics))
                Spacer(minLength: 0)
                if let aside = model.aside {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(aside.label).font(.system(size: CGFloat(metrics.metaSize) - 1, weight: .medium))
                            .foregroundStyle(Color(palette.textSecondary))
                        Text(aside.value).font(.system(size: metrics.type(14), weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(aside.color ?? Color(palette.text))
                    }
                    .lineLimit(1)
                }
            }
            .frame(height: Self.valueSize(metrics), alignment: .bottomLeading)
            Spacer().frame(height: 4)
            Text(model.detail).font(.system(size: CGFloat(metrics.metaSize)))
                .foregroundStyle(Color(palette.textSecondary)).lineLimit(1).truncationMode(.tail)
                .frame(height: Self.detailHeight(metrics))
            Spacer().frame(height: 8)
            gauge.frame(height: 5)
        }
    }

    private var compact: some View {
        HStack(spacing: 8) {
            SourceTile(icon: model.icon, source: model.source)
            if model.titleInCompact {
                Text(model.title).font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                    .foregroundStyle(Color(palette.textSecondary)).lineLimit(1)
                Spacer(minLength: 4)
            }
            number(size: CGFloat(metrics.titleSize) + 3)
            if !model.titleInCompact { Spacer(minLength: 0) }
            if let aside = model.aside {
                (Text(aside.label.lowercased() + " ").foregroundStyle(Color(palette.textSecondary))
                    + Text(aside.value).fontWeight(.semibold).foregroundStyle(aside.color ?? Color(palette.text)))
                    .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                    .lineLimit(1)
            }
            if !model.controls.isEmpty { Spacer(minLength: 4); controls }
        }
    }

    /// The tile's buttons; each takes its own tap, so the tile's `action` does not fire with it.
    @ViewBuilder private var controls: some View {
        if !model.controls.isEmpty {
            HStack(spacing: 4) {
                ForEach(model.controls) { control in
                    CircleButton(
                        symbol: control.symbol, size: CGFloat(metrics.tile), filled: control.filled,
                        help: control.help, action: control.action
                    )
                    .disabled(!control.enabled)
                    .opacity(control.enabled ? 1 : 0.35)
                }
            }
        }
    }

    private func number(size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(model.value)
                .font(.system(size: size, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(model.valueColor ?? Color(palette.text))
                .contentTransition(.numericText())
            if let unit = model.unit {
                Text(unit).font(.system(size: max(size * 0.42, metrics.type(10)), weight: .semibold))
                    .foregroundStyle(Color(palette.textSecondary))
            }
        }
        .lineLimit(1)
    }

    @ViewBuilder private var gauge: some View {
        switch model.gauge {
        case .none:
            Color.clear
        case .bar(let fraction, let color):
            UsageBar(fraction: fraction, color: color, height: 5)
        case .stack(let parts):
            let total = max(parts.reduce(0) { $0 + $1.0 }, 1)
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                        Capsule().fill(part.1).frame(width: max((geo.size.width - 2 * CGFloat(parts.count - 1)) * part.0 / total, 0))
                    }
                }
            }
        case .dots(let total, let done, let color):
            HStack(spacing: 4) {
                ForEach(0..<max(total, 0), id: \.self) { i in
                    Circle().fill(i < done ? color : Color(palette.text).opacity(0.15)).frame(width: 5, height: 5)
                }
            }
        }
    }
}
