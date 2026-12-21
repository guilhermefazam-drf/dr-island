import AppKit
import DrIslandCore
import SwiftUI

/// Bento's strip of recent events under the lists: the latest alerts side by side, each with where it came from and
/// when. At Compacto it is one line: how many, and the latest.
struct BentoEventStrip: View {
    let entries: [AlertEntry]
    /// How many events fit side by side.
    let slots: Int
    let openAll: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    nonisolated private static let chipHeight: CGFloat = 40

    /// The calm look is always one line; otherwise a header and a row of chips (one line at Compacto).
    nonisolated static func contentHeight(_ m: IslandMetrics, quiet: Bool = false) -> CGFloat {
        m.rowHasMeta && !quiet ? CGFloat(m.cardHeader) + 4 + chipHeight : CGFloat(m.rowHeight)
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Group {
                if palette.quietChrome {
                    quiet(now: context.date)
                } else if metrics.rowHasMeta {
                    regular(now: context.date)
                } else {
                    compact(now: context.date)
                }
            }
        }
        .frame(height: Self.contentHeight(metrics, quiet: palette.quietChrome), alignment: .top)
        .blockCard()
    }

    private func regular(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            CardHeader(title: "Avisos", icon: "bell", source: .alerts) {
                Button(action: openAll) { Text("ver tudo").foregroundStyle(Color(palette.info)) }
                    .buttonStyle(.plain).pointingHandCursor()
            }
            HStack(spacing: 8) {
                ForEach(entries.prefix(slots)) { chip($0, now: now) }
                // Keep the chips one width whatever the count.
                ForEach(0..<max(slots - entries.count, 0), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
            }
            .frame(height: Self.chipHeight)
        }
    }

    private func chip(_ entry: AlertEntry, now: Date) -> some View {
        let content = VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(entry.source.title.uppercased())
                    .foregroundStyle(palette.quietChrome ? Color(palette.textTertiary) : entry.tone.color(in: palette))
                Spacer(minLength: 4)
                Text(AlertsBlock.relative(entry.date, now: now)).foregroundStyle(Color(palette.textTertiary)).monospacedDigit()
            }
            .font(.system(size: CGFloat(metrics.metaSize) - 1, weight: .bold))
            Text(entry.displayMessage)
                .font(.system(size: CGFloat(metrics.metaSize)))
                .foregroundStyle(Color(palette.text))
                .lineLimit(1).truncationMode(.tail)
        }
        .padding(.horizontal, 9)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(palette.surfaceRaised)))
        .contentShape(Rectangle())
        .islandTip(entry.displayMessage)
        return Group {
            if let url = entry.destination {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    content
                }.buttonStyle(.plain).pointingHandCursor()
            } else {
                content
            }
        }
    }

    /// The calm look: one line, no chips. A bell, the latest events («CI passou: #2649 · 1 h») with a dot only when
    /// one needs the user or something broke, and «ver tudo».
    private func quiet(now: Date) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "bell")
                .font(.system(size: CGFloat(metrics.metaSize)))
                .foregroundStyle(Color(palette.textTertiary))
            ForEach(entries.prefix(slots)) { entry in
                let item = HStack(spacing: 6) {
                    if let mark = palette.mark(for: RowEmphasis(tone: entry.tone)) {
                        Circle().fill(Color(mark)).frame(width: 5, height: 5)
                    }
                    Text(Self.shortMessage(entry)).foregroundStyle(Color(palette.textSecondary))
                        .lineLimit(1).truncationMode(.tail)
                    Text(AlertsBlock.relative(entry.date, now: now)).foregroundStyle(Color(palette.textTertiary))
                        .monospacedDigit().fixedSize()
                }
                .font(.system(size: CGFloat(metrics.metaSize)))
                .islandTip(entry.displayMessage)
                if let url = entry.destination {
                    Button { NSWorkspace.shared.open(url) } label: { item }.buttonStyle(.plain).pointingHandCursor()
                } else {
                    item
                }
            }
            Spacer(minLength: 4)
            Button(action: openAll) { Text("ver tudo").foregroundStyle(Color(palette.textSecondary)) }
                .buttonStyle(.plain).pointingHandCursor()
                .font(.system(size: CGFloat(metrics.metaSize)))
        }
        .frame(height: CGFloat(metrics.rowHeight))
    }

    /// The message without its origin («GIT - CI passou: #2649» → «CI passou: #2649»).
    private static func shortMessage(_ entry: AlertEntry) -> String {
        let prefix = entry.kind.origin + " - "
        return entry.message.hasPrefix(prefix) ? String(entry.message.dropFirst(prefix.count)) : entry.message
    }

    private func compact(now: Date) -> some View {
        HStack(spacing: 8) {
            SourceTile(icon: "bell", source: .alerts)
            if let latest = entries.first {
                (Text("Último aviso").fontWeight(.semibold).foregroundColor(Color(palette.text))
                    + Text(" · \(latest.displayMessage) · \(AlertsBlock.relative(latest.date, now: now))"))
                    .font(.system(size: CGFloat(metrics.bodySize)))
                    .foregroundStyle(Color(palette.textSecondary))
                    .lineLimit(1).truncationMode(.tail)
            }
            Spacer(minLength: 4)
            Button(action: openAll) { Text("ver tudo").foregroundStyle(Color(palette.info)) }
                .buttonStyle(.plain).pointingHandCursor()
                .font(.system(size: CGFloat(metrics.metaSize)))
        }
        .frame(height: CGFloat(metrics.rowHeight))
    }
}
