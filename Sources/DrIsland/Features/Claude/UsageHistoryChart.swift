import DrIslandCore
import SwiftUI

/// Peak session usage for the last 14 days in the «Brilho» style (`ChartGlow`): the first seven (faintest) are the
/// previous week, for comparison, this week is dimmed and today is fully lit with a glow.
struct UsageHistoryChart: View {
    let history: [DayUsage]
    /// The amber and red limits (percentages), so each bar has the colour it had that day.
    let amber: Double
    let red: Double
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    nonisolated static func contentHeight(_ m: IslandMetrics) -> CGFloat { CGFloat(m.cardHeader) + 6 + IslandLayout.historyContent(m) }

    var body: some View {
        let days = UsageHistory.lastDays(14, from: history)
        VStack(alignment: .leading, spacing: 6) {
            CardHeader(title: "Uso · 14 dias", icon: "chart.bar", source: .history)
            chart(days)
        }
        .frame(height: Self.contentHeight(metrics), alignment: .top)
        .blockCard()
    }

    private func chart(_ days: [(date: Date, usage: DayUsage?)]) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(Array(days.enumerated()), id: \.element.date) { index, entry in
                    let peak = entry.usage?.sessionPeak
                    let isToday = index == days.count - 1
                    // The calm look keeps the green for the ring only: a normal day here is grey.
                    let level = peak.map { UsageLevel.level(forFraction: $0, amber: amber, red: red) }
                    let color = peak.map {
                        palette.quietChrome && level == .normal
                            ? Color(palette.textSecondary) : Brand.color(forFraction: $0, amber: amber, red: red, palette: palette)
                    }
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        // Square on the baseline, rounded at the top; a day without data is a faint stub.
                        UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
                            .fill(color ?? Color(palette.text).opacity(0.1))
                            .opacity(index < 7 ? 0.28 : isToday ? 1 : ChartGlow.dimmed + 0.2)
                            .frame(height: peak.map { max(3, metrics.type(28) * $0) } ?? 2)
                            .frame(maxWidth: 12)
                            .glow(color ?? .clear, palette, radius: isToday && color != nil ? 5 : 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: metrics.type(28), maxHeight: metrics.type(28))
                    .islandTip(
                        "\(entry.date.formatted(.dateTime.weekday(.wide).day().month())): \(peak.map { "\(Int(($0 * 100).rounded()))%" } ?? "sem dados")"
                    )
                }
            }
            Rectangle().fill(Color(palette.text).opacity(0.1)).frame(height: 0.5)
            HStack(spacing: 3) {
                ForEach(days, id: \.date) { entry in
                    Text(entry.date.formatted(.dateTime.weekday(.narrow)))
                        .font(.system(size: metrics.type(8))).foregroundStyle(Color(palette.textTertiary)).frame(maxWidth: .infinity)
                }
            }
        }
        .frame(height: IslandLayout.historyContent(metrics), alignment: .bottom)
    }
}
