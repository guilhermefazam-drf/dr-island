import DrIslandCore
import SwiftUI

/// Where the island sits on each screen (it is dragged there), with a button back to the centre or the notch.
struct ScreenPlacementRows: View {
    @AppStorage(SettingsKey.islandPlacements) private var placementsJSON = "{}"
    @State private var screens = NSScreen.screens

    var body: some View {
        let placements = IslandPlacements.decode(placementsJSON)
        ForEach(screens, id: \.stableID) { screen in
            let placement = placements[screen.stableID]
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(screen.localizedName)
                    Text(placement?.label ?? (screen.safeAreaInsets.top > 0 ? "No notch" : "Centro")).font(.caption).foregroundStyle(
                        .secondary)
                }
                Spacer()
                Button(screen.safeAreaInsets.top > 0 ? "Repor no notch" : "Repor ao centro") {
                    Settings.setPlacement(nil, forScreen: screen.stableID)
                }
                .disabled(placement == nil)
            }
        }
        Text(
            "Arrasta a ilha para a mudar de sítio: em cima, em baixo ou numa lateral. No notch, carrega em ⌘ enquanto a arrastas (sem ⌘ ela abre ao passar o rato)."
        )
        .font(.caption).foregroundStyle(.secondary)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            screens = NSScreen.screens
        }
    }
}
