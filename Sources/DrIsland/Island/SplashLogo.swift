import SwiftUI

/// The launch splash logo, in three beats: the speech-bubble mark pops out of a blur, the wordmark is written out
/// from behind it left to right, then a soft highlight sweeps across once. With Reduce Motion it only fades in.
struct SplashLogo: View {
    let image: NSImage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var markIn = false
    @State private var wordProgress: CGFloat = 0
    @State private var sheen: CGFloat = -1

    /// Share of the logo's width taken by the speech-bubble mark (54 of 240 in the SVG's view box), plus a little air.
    private static let markFraction: CGFloat = 60.0 / 240.0
    private static let aspect: CGFloat = 240.0 / 42.0

    private var logo: some View {
        Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
    }

    var body: some View {
        if reduceMotion {
            logo
                .opacity(markIn ? 1 : 0)
                .task {
                    try? await Task.sleep(for: .milliseconds(100))
                    withAnimation(.easeOut(duration: 0.3)) { markIn = true }
                }
        } else {
            animated
        }
    }

    private var animated: some View {
        GeometryReader { geo in
            let height = min(geo.size.height, geo.size.width / Self.aspect)
            let width = height * Self.aspect
            let markWidth = width * Self.markFraction
            let wordWidth = width - markWidth
            ZStack(alignment: .leading) {
                // The mark: pops in with a spring, from a blur, slightly below.
                logo
                    .mask(alignment: .leading) { Rectangle().frame(width: markWidth) }
                    .scaleEffect(markIn ? 1 : 0.55, anchor: UnitPoint(x: Self.markFraction / 2, y: 0.5))
                    .blur(radius: markIn ? 0 : 6)
                    .offset(y: markIn ? 0 : 4)
                    .opacity(markIn ? 1 : 0)
                // The wordmark: uncovered left to right, drifting in a few points behind the wipe.
                logo
                    .mask(alignment: .leading) {
                        HStack(spacing: 0) {
                            Color.clear.frame(width: markWidth)
                            LinearGradient(
                                stops: [.init(color: .black, location: 0.85), .init(color: .clear, location: 1)],
                                startPoint: .leading, endPoint: .trailing
                            )
                            .frame(width: wordWidth * wordProgress)
                        }
                    }
                    .offset(x: (1 - wordProgress) * -6)
                    .opacity(wordProgress > 0 ? 1 : 0)
                // One soft highlight across the whole logo.
                LinearGradient(colors: [.clear, .white.opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: width * 0.22)
                    .rotationEffect(.degrees(16))
                    .offset(x: (sheen + 1) / 2 * (width * 1.22) - width * 0.22)
                    .frame(width: width, alignment: .leading)
                    .mask { logo }
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)
            }
            .frame(width: width, height: height)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task {
            // The mini island is still growing out of the notch: the mark arrives a beat later.
            try? await Task.sleep(for: .milliseconds(260))
            withAnimation(.spring(response: 0.5, dampingFraction: 0.66)) { markIn = true }
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.7)) { wordProgress = 1 }
            try? await Task.sleep(for: .milliseconds(750))
            withAnimation(.easeInOut(duration: 0.85)) { sheen = 1 }
        }
    }
}
