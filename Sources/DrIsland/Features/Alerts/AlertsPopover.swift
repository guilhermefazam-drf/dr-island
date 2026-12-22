import AppKit
import DrIslandCore
import SwiftUI

/// The list the header bell opens, inside the island: the latest alerts on one line each, a dot only when an unread one needs
/// the user (accent) or something broke (red), and «Ver histórico» at the end.
struct AlertsPopover: View {
    let entries: [AlertEntry]
    let unreadSince: Date
    let openAll: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    static let width: CGFloat = 320

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(alignment: .leading, spacing: 0) {
                if entries.isEmpty {
                    Text("Sem avisos").font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.textSecondary))
                        .padding(.vertical, 6)
                }
                ForEach(entries) { row($0, now: context.date) }
                Divider().padding(.vertical, 4)
                Button(action: openAll) {
                    Text("Ver histórico").font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary))
                        .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain).pointingHandCursor()
            }
        }
        .padding(10)
        .frame(width: Self.width)
        .background {
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
            shape.fill(Color(palette.surfaceRaised.over(palette.base.last ?? ThemeColor(0x000000))))
                .overlay(shape.strokeBorder(Color(palette.border), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 16, y: 6)
        }
    }

    private func row(_ entry: AlertEntry, now: Date) -> some View {
        let mark = entry.date > unreadSince ? palette.mark(for: RowEmphasis(tone: entry.tone)) : nil
        let content = HStack(spacing: 8) {
            Circle().fill(mark.map(Color.init) ?? .clear).frame(width: 5, height: 5)
            Text(entry.source.title).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textTertiary))
                .frame(width: 34, alignment: .leading)
            Text(entry.shortMessage).font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.text))
                .lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            Text(AlertsBlock.relative(entry.date, now: now)).font(.system(size: CGFloat(metrics.metaSize)))
                .foregroundStyle(Color(palette.textTertiary)).monospacedDigit()
        }
        .frame(height: 24)
        .contentShape(Rectangle())
        .islandTip(entry.displayMessage)
        return Group {
            if let url = entry.destination {
                Button { NSWorkspace.shared.open(url) } label: { content }.buttonStyle(.plain).pointingHandCursor()
            } else {
                content
            }
        }
    }
}
