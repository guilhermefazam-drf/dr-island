import DrIslandCore
import SwiftUI

/// The music beside the closed notch: the wave and play/pause. What is playing, and the other controls, are in the open
/// island's card.
struct PlayingWingView: View {
    let store: MusicStore
    let palette: IslandPalette
    let notchHeight: CGFloat
    let reduceMotion: Bool

    private var barColors: [Color] {
        (0..<PlayingWing.barCount).map { Color(palette.glow(at: Double($0) / Double(PlayingWing.barCount - 1))) }
    }

    var body: some View {
        let playing = store.isPlaying
        HStack(spacing: PlayingWing.spacing) {
            PlayingBars(colors: barColors, motion: !playing ? .paused : reduceMotion ? .still : .moving)
                .frame(width: PlayingWing.bars.width, height: PlayingWing.bars.height)
                .accessibilityHidden(true)
            CircleButton(
                symbol: playing ? "pause.fill" : "play.fill", size: PlayingWing.button(notchHeight: notchHeight), filled: true, help: ""
            ) { store.playPause() }
            .accessibilityLabel(playing ? "Pausar" : "Tocar")
        }
        .padding(.horizontal, PlayingWing.padding)
        .frame(width: PlayingWing.width(notchHeight: notchHeight), height: notchHeight)
        .environment(\.islandPalette, palette)
    }
}
