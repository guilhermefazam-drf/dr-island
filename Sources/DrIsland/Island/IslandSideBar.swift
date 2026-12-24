import DrIslandCore
import SwiftUI

/// The closed island on a side of the screen: a narrow black column against the edge with the day's numbers stacked,
/// and the Claude border filling round it.
struct IslandSideBar: View {
    let parts: [IslandBarPart]
    let claudeColor: Color
    /// The 5-hour session used, nil before the first reading (no border fill then).
    let claudeFraction: Double?
    let palette: IslandPalette
    /// Against the left edge (square corners on that side) or the right one.
    let leftEdge: Bool
    var thickness: CGFloat = 3
    /// The alert pulse, in the change's colour, while it flashes.
    var pulseColor: Color = .clear
    var pulseOpacity: Double = 0

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: leftEdge ? 0 : 12, bottomLeadingRadius: leftEdge ? 0 : 12,
            bottomTrailingRadius: leftEdge ? 12 : 0, topTrailingRadius: leftEdge ? 12 : 0)
        VStack(spacing: 10) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in view(for: part) }
        }
        .font(.system(size: 10, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(Color.white.opacity(0.9))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(width: IslandPlacement.sideBarSize.width, height: IslandPlacement.sideBarSize.height)
        .background(shape.fill(Color.black))
        .overlay {
            ZStack {
                shape.stroke(Color.white.opacity(0.14), lineWidth: thickness)
                if let claudeFraction, claudeFraction > 0.001 {
                    shape.trim(from: 0, to: claudeFraction)
                        .stroke(claudeColor, style: StrokeStyle(lineWidth: thickness, lineCap: .round))
                        .shadow(color: claudeColor.opacity(0.5), radius: 3)
                }
                shape.stroke(pulseColor, style: StrokeStyle(lineWidth: thickness + 1.5))
                    .shadow(color: pulseColor.opacity(0.9), radius: 7)
                    .opacity(pulseOpacity)
            }
        }
    }

    @ViewBuilder private func view(for part: IslandBarPart) -> some View {
        switch part {
        case .claude(let percent):
            cell("gauge.with.dots.needle.33percent", "\(percent)%", color: claudeColor)
        case .pullRequests(let count, let attention):
            cell(
                "arrow.triangle.pull", "\(count)",
                color: attention == .critical ? Color(palette.red) : attention == .warning ? Color(palette.amber) : nil)
        case .jira(let tasks, let approvals):
            cell("checklist", "\(tasks)", color: nil)
            if approvals > 0 { cell("checkmark.seal", "\(approvals)", color: nil) }
        case .focus(let remaining):
            cell("timer", IslandBar.clock(remaining), color: Color(palette.accent))
        case .music:
            cell("music.note", nil, color: nil)
        }
    }

    private func cell(_ symbol: String, _ text: String?, color: Color?) -> some View {
        VStack(spacing: 2) {
            Image(systemName: symbol).font(.system(size: 11, weight: .semibold))
            if let text { Text(text) }
        }
        .foregroundStyle(color ?? Color.white.opacity(0.9))
    }
}
