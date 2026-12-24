import DrIslandCore
import SwiftUI

/// The shortcuts, in both themes: small, grey icons at the footer's left end, in colour
/// under the pointer. In Bento what is playing comes first, as a small cover with play/pause.
struct FooterShortcuts: View {
    let shortcuts: [DevShortcut]
    var music: MusicStore?
    /// The footer row's height.
    let height: CGFloat
    @State private var hovered: String?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    private static let icon: CGFloat = 16
    /// What a click has to hit: the icon and half the gap on each side, taller than the row.
    private static let target: CGFloat = 24
    /// Share of an app icon's canvas taken by its artwork (Apple's icon grid: 824 of 1024 pt).
    private static let artwork: CGFloat = 824.0 / 1024.0

    var body: some View {
        HStack(spacing: 8) {
            if let music, let playing = music.nowPlaying {
                nowPlaying(music, playing)
                if !shortcuts.isEmpty { Divider().frame(height: Self.icon * 0.8) }
            }
            ForEach(shortcuts, id: \.id) { shortcut in
                let isHovered = hovered == shortcut.id
                Button {
                    ShortcutLauncher.open(shortcut)
                } label: {
                    Image(nsImage: AppIcons.icon(forFile: shortcut.appPath))
                        .resizable().interpolation(.high)
                        .frame(width: Self.icon / Self.artwork, height: Self.icon / Self.artwork)
                        .frame(width: Self.icon, height: Self.icon)
                        .saturation(isHovered ? 1 : 0)
                        .opacity(isHovered ? 1 : 0.6)
                        .animation(.easeOut(duration: 0.15), value: isHovered)
                        .frame(width: Self.target, height: Self.target)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, (Self.icon - Self.target) / 2)  // the icons keep their places
                .pointingHandCursor()
                .onHover { inside in
                    if inside { hovered = shortcut.id } else if hovered == shortcut.id { hovered = nil }
                }
                .islandTip(shortcut.folder.map { "\(shortcut.name) · \(($0 as NSString).lastPathComponent)" } ?? shortcut.name)
            }
        }
        .frame(height: height)
    }

    private func nowPlaying(_ store: MusicStore, _ playing: NowPlaying) -> some View {
        Button {
            store.playPause()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: playing.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: metrics.type(9), weight: .bold))
                Text(playing.title).font(.system(size: metrics.type(11))).lineLimit(1)
                    .frame(maxWidth: metrics.type(110), alignment: .leading)
            }
            .foregroundStyle(Color(palette.textSecondary))
        }
        .buttonStyle(.plain)
        .pointingHandCursor()
        .islandTip((playing.artist.isEmpty ? playing.title : "\(playing.title) · \(playing.artist)") + (playing.isPlaying ? " · Pausar" : " · Tocar"))
    }
}
