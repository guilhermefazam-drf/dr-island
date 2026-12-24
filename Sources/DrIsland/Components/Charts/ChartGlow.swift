import Charts
import DrIslandCore
import SwiftUI

/// The «Brilho» chart language every chart shares: data in the theme's colours with a soft glow of the same colour,
/// rounded bars where only the ones that matter (now, peak, latest) are fully lit and the rest dimmed, quiet grids and
/// a breathing dot on the current value. Light themes keep the colours but drop most of the glow, which only reads on a
/// dark plot.
enum ChartGlow {
    /// Opacity of the bars that are not the focus.
    static let dimmed = 0.45
    static func radius(_ palette: IslandPalette, _ base: CGFloat) -> CGFloat { palette.isLight ? base * 0.35 : base }
    static func strength(_ palette: IslandPalette) -> Double { palette.isLight ? 0.3 : 0.8 }
    static func grid(_ palette: IslandPalette) -> Color { Color(palette.text).opacity(0.06) }
}

extension View {
    /// A soft halo of `color` around the view.
    func glow(_ color: Color, _ palette: IslandPalette, radius: CGFloat = 4) -> some View {
        shadow(color: color.opacity(ChartGlow.strength(palette)), radius: ChartGlow.radius(palette, radius))
    }
}

extension ChartContent {
    /// A soft halo of `color` around the mark.
    func glow(_ color: Color, _ palette: IslandPalette, radius: CGFloat = 4) -> some ChartContent {
        shadow(color: color.opacity(ChartGlow.strength(palette)), radius: ChartGlow.radius(palette, radius))
    }
}

/// The current value's dot: solid, ringed in the plot's colour, glowing, with a halo that breathes out a few times when
/// the chart shows (still when the system asks for reduced motion).
struct PulseDot: View {
    let color: Color
    let ring: Color
    var size: CGFloat = 8
    @Environment(\.islandPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.islandContentHidden) private var contentHidden

    var body: some View {
        ZStack {
            // The breathing halo only exists while the island shows it: the animation keeps redrawing even when faded out.
            if reduceMotion || contentHidden {
                Circle().fill(color.opacity(0.4)).frame(width: size * 2.6, height: size * 2.6).scaleEffect(0.45).opacity(0.9)
            } else {
                Breath(color: color, size: size * 2.6)
            }
            Circle().fill(color).frame(width: size, height: size)
                .background(Circle().fill(ring).padding(-2))
                .glow(color, palette, radius: 4)
        }
        .frame(width: size * 2.6, height: size * 2.6)
    }

    /// The expanding, fading halo; starts breathing as it appears and then rests, faded out. Each frame redraws the whole
    /// chart it sits in (a third of a core), so it must not loop for as long as the page is open.
    private struct Breath: View {
        let color: Color
        let size: CGFloat
        @State private var breathing = false
        private static let breaths = 3

        var body: some View {
            Circle().fill(color.opacity(0.4))
                .frame(width: size, height: size)
                .scaleEffect(breathing ? 1 : 0.45)
                .opacity(breathing ? 0 : 0.9)
                .onAppear {
                    withAnimation(.easeOut(duration: 1.8).repeatCount(Self.breaths, autoreverses: false)) { breathing = true }
                }
        }
    }
}
