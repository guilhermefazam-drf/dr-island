import DrIslandCore
import SwiftUI

/// The calm look's alerts: a bell in the header with the unread count; a click opens `AlertsPopover` under it.
/// With alerts not read yet it takes the accent colour, and it bounces each time `ring` changes.
struct AlertsBell: View {
    let unreadCount: Int
    let isOpen: Bool
    let height: CGFloat
    let ink: Color
    let accent: Color
    let ring: Int
    let toggle: () -> Void

    private var hasNew: Bool { unreadCount > 0 }

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 3) {
                Image(systemName: isOpen || hasNew ? "bell.fill" : "bell").font(.system(size: 12))
                    .symbolEffect(.bounce, value: ring)
                if hasNew { Text("\(unreadCount)").font(.system(size: 11)).monospacedDigit() }
            }
            .foregroundStyle(hasNew ? accent : ink.opacity(isOpen ? 0.9 : 0.65))
            .padding(.horizontal, 6)
            .frame(height: height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .pointingHandCursor()
        .islandTip(hasNew ? "Avisos · \(unreadCount) por ler" : "Avisos")
    }
}
