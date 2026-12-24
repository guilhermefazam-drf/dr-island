import SwiftUI

/// The launch splash logo, after the Doutor Finanças preloader: the speech bubble pops in at the centre with a little
/// overshoot, slides to the left while «doutorfinanças» slides out from behind it, holds, then folds back into the
/// bubble, which shrinks away just before the mini island closes. With Reduce Motion it only fades in.
struct SplashLogo: View {
    let image: NSImage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var markScale: CGFloat = 0
    /// 0: the bubble alone at the centre; 1: the whole logo in place.
    @State private var slide: CGFloat = 0
    @State private var motionBlur: CGFloat = 0
    @State private var faded = false

    /// The bubble's share of the logo's width (54.35 of 240 in the SVG's view box).
    private static let markFraction: CGFloat = 54.35 / 240.0
    private static let aspect: CGFloat = 240.0 / 42.0

    private var logo: some View {
        Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
    }

    var body: some View {
        if reduceMotion {
            logo
                .opacity(faded ? 1 : 0)
                .task {
                    try? await Task.sleep(for: .milliseconds(100))
                    withAnimation(.easeOut(duration: 0.3)) { faded = true }
                }
        } else {
            animated
        }
    }

    private var animated: some View {
        GeometryReader { geo in
            let height = min(geo.size.height, geo.size.width / Self.aspect)
            let width = height * Self.aspect
            let mark = width * Self.markFraction
            let centred = (width - mark) / 2
            let markX = centred * (1 - slide)
            // The wordmark starts tucked behind the bubble (its end at the bubble's right edge) and slides out with it.
            let wordStart = centred + mark - width
            let wordX = wordStart * (1 - slide)
            let edge = markX + mark
            ZStack(alignment: .topLeading) {
                // The wordmark, only to the right of the bubble's current edge, so it seems to come out from behind it.
                logo
                    .mask(alignment: .leading) { Rectangle().padding(.leading, mark) }
                    .offset(x: wordX)
                    .frame(width: width, height: height, alignment: .leading)
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: max(width - edge, 0)).offset(x: edge)
                    }
                    .opacity(slide > 0.01 ? 1 : 0)
                // The bubble.
                logo
                    .mask(alignment: .leading) { Rectangle().frame(width: mark) }
                    .scaleEffect(markScale, anchor: UnitPoint(x: Self.markFraction / 2, y: 0.5))
                    .offset(x: markX)
                    .frame(width: width, height: height, alignment: .leading)
            }
            .blur(radius: motionBlur)
            .frame(width: width, height: height)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .task { await play() }
    }

    private func play() async {
        // The mini island is still growing out of the notch: the bubble arrives a beat later.
        try? await Task.sleep(for: .milliseconds(240))
        withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) { markScale = 1 }
        try? await Task.sleep(for: .milliseconds(520))
        await move(to: 1, duration: 0.6)
        // Hold the whole logo, then fold it back just before the mini island closes (3.5 s after it opened).
        try? await Task.sleep(for: .milliseconds(1100))
        await move(to: 0, duration: 0.45)
        try? await Task.sleep(for: .milliseconds(60))
        withAnimation(.easeIn(duration: 0.22)) { markScale = 0 }
    }

    /// Slides the bubble and the wordmark, with a short motion blur while they move.
    private func move(to target: CGFloat, duration: Double) async {
        withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: duration)) { slide = target }
        withAnimation(.easeIn(duration: duration * 0.4)) { motionBlur = 1.6 }
        try? await Task.sleep(for: .milliseconds(Int(duration * 400)))
        withAnimation(.easeOut(duration: duration * 0.6)) { motionBlur = 0 }
        try? await Task.sleep(for: .milliseconds(Int(duration * 600)))
    }
}
