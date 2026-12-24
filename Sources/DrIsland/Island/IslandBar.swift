import DrIslandCore
import SwiftUI

/// The closed island off-centre: the day's numbers in one line, drawn inside the black bar.
struct IslandBar: View {
    let parts: [IslandBarPart]
    /// The Claude part's colour (the same thresholds as the border).
    let claudeColor: Color
    /// Drawn on black, so a light theme keeps the dark colours.
    let palette: IslandPalette

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                if index > 0 { Text("·").foregroundStyle(Color.white.opacity(0.35)) }
                view(for: part)
            }
        }
        .font(.system(size: 11, weight: .semibold, design: .rounded))
        .monospacedDigit()
        .foregroundStyle(Color.white.opacity(0.9))
        .lineLimit(1)
        .contentTransition(.numericText())
        .animation(.snappy(duration: 0.3), value: parts)
        .padding(.horizontal, 14)
    }

    @ViewBuilder private func view(for part: IslandBarPart) -> some View {
        switch part {
        case .claude(let percent):
            label("gauge.with.dots.needle.33percent", "\(percent)%", color: claudeColor)
        case .pullRequests(let count, let attention):
            label("arrow.triangle.pull", "\(count)", color: attentionColor(attention))
        case .jira(let tasks, let approvals):
            HStack(spacing: 5) {
                label("checklist", "\(tasks)", color: nil)
                if approvals > 0 { label("checkmark.seal", "\(approvals)", color: nil) }
            }
        case .focus(let remaining):
            label("timer", Self.clock(remaining), color: Color(palette.accent))
        case .music(let title):
            HStack(spacing: 4) {
                Image(systemName: "music.note").font(.system(size: 10, weight: .semibold))
                // Cut short, not sliding: the bar is up all day, and a moving title would redraw it all day too.
                Text(title).font(.system(size: 11, weight: .medium)).foregroundStyle(Color.white.opacity(0.8))
                    .truncationMode(.tail)
            }
        }
    }

    private func label(_ symbol: String, _ text: String, color: Color?) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol).font(.system(size: 10, weight: .semibold))
            Text(text)
        }
        .foregroundStyle(color ?? Color.white.opacity(0.9))
        .fixedSize()
    }

    private func attentionColor(_ attention: PullRequest.Attention) -> Color? {
        switch attention {
        case .critical: Color(palette.red)
        case .warning: Color(palette.amber)
        case .none: nil
        }
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(Int(seconds.rounded()), 0)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
