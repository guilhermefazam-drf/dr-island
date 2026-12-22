import DrIslandCore
import SwiftUI

/// The calm look's alerts: a bell in the header with today's count; a click opens `AlertsPopover` under it.
struct AlertsBell: View {
    let todayCount: Int
    let isOpen: Bool
    let height: CGFloat
    let ink: Color
    let toggle: () -> Void

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 3) {
                Image(systemName: isOpen ? "bell.fill" : "bell").font(.system(size: 12))
                if todayCount > 0 { Text("\(todayCount)").font(.system(size: 11)).monospacedDigit() }
            }
            .foregroundStyle(ink.opacity(isOpen ? 0.9 : 0.65))
            .padding(.horizontal, 6)
            .frame(height: height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointingHandCursor()
        .islandTip(todayCount == 0 ? "Avisos" : "Avisos · \(todayCount) hoje")
    }
}
