import SwiftUI
import DrIslandCore

/// Where the island sits on each screen without a notch (it is dragged there), with a button back to the centre.
struct ScreenPlacementRows: View {
    @AppStorage(SettingsKey.islandPlacements) private var placementsJSON = "{}"
    @State private var screens = NSScreen.screens

    var body: some View {
        let placements = IslandPlacements.decode(placementsJSON)
        ForEach(screens.filter { $0.safeAreaInsets.top == 0 }, id: \.stableID) { screen in
            let placement = placements[screen.stableID]
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(screen.localizedName)
                    Text(placement?.label ?? "Centro").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Repor ao centro") { Settings.setPlacement(nil, forScreen: screen.stableID) }
                    .disabled(placement == nil)
            }
        }
        Text("Arrasta a ilha para a mudar de sítio (ecrãs sem notch): em cima, em baixo ou numa lateral.")
            .font(.caption).foregroundStyle(.secondary)
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
                screens = NSScreen.screens
            }
    }
}
