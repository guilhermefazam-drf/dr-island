import DrIslandCore
import SwiftUI

/// ‹ or › next to the sprint's name.
struct SprintStepButton: View {
    let systemImage: String
    let label: String
    let action: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: metrics.type(9), weight: .bold))
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -4)  // easier to hit without taking room from the sprint's name
        .foregroundStyle(Color(palette.textSecondary))
        .accessibilityLabel(label)
    }
}
