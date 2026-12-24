import AppKit
import DrIslandCore
import SwiftUI

/// A small symmetric wave that moves while music plays, beside the closed notch (made up: it does not follow the
/// sound). Paused, it folds into a row of dots. Core Animation moves it, not SwiftUI: it can be up for hours, and this
/// way the app does no work per frame.
struct PlayingBars: NSViewRepresentable {
    enum Motion { case moving, still, paused }

    let colors: [Color]
    let motion: Motion

    func makeNSView(context: Context) -> PlayingBarsView { PlayingBarsView(frame: CGRect(origin: .zero, size: PlayingWing.bars)) }

    func updateNSView(_ view: PlayingBarsView, context: Context) { view.update(colors: colors.map { NSColor($0) }, motion: motion) }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: PlayingBarsView, context: Context) -> CGSize? { PlayingWing.bars }
}

final class PlayingBarsView: NSView {
    /// The heights each bar goes through, as fractions of the view's; the first is its height at rest. Taller in the
    /// middle, and each with its own length, so the wave never looks like a loop.
    private static let waves: [(steps: [CGFloat], duration: CFTimeInterval)] = [
        ([0.28, 0.42, 0.2, 0.36, 0.28], 1.7), ([0.5, 0.3, 0.68, 0.4, 0.5], 1.45), ([0.76, 0.48, 0.9, 0.38, 0.76], 1.25),
        ([1, 0.58, 0.82, 0.44, 1], 1.35), ([0.7, 0.94, 0.42, 0.8, 0.7], 1.15), ([0.46, 0.66, 0.3, 0.56, 0.46], 1.55),
        ([0.26, 0.2, 0.44, 0.3, 0.26], 1.8),
    ]
    private static let animationKey = "wave"

    private let bars = PlayingBarsView.waves.map { _ in CALayer() }
    private var motion = PlayingBars.Motion.paused

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for (index, bar) in bars.enumerated() {
            let step = PlayingWing.barWidth + PlayingWing.barGap
            bar.position = CGPoint(x: PlayingWing.barWidth / 2 + CGFloat(index) * step, y: frame.height / 2)
            bar.bounds = CGRect(x: 0, y: 0, width: PlayingWing.barWidth, height: PlayingWing.barWidth)
            bar.cornerRadius = PlayingWing.barWidth / 2
            layer?.addSublayer(bar)
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func update(colors: [NSColor], motion: PlayingBars.Motion) {
        self.motion = motion
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.25)
        for (index, bar) in bars.enumerated() {
            if index < colors.count { bar.backgroundColor = colors[index].cgColor }
            bar.opacity = motion == .paused ? 0.6 : 1
            bar.bounds.size.height = motion == .paused ? PlayingWing.barWidth : bounds.height * Self.waves[index].steps[0]
        }
        CATransaction.commit()
        animate()
    }

    // Leaving a window drops the animations, so they start again on arriving in one.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        animate()
    }

    private func animate() {
        for (bar, wave) in zip(bars, Self.waves) {
            guard motion == .moving, window != nil else { bar.removeAnimation(forKey: Self.animationKey); continue }
            guard bar.animation(forKey: Self.animationKey) == nil else { continue }
            let animation = CAKeyframeAnimation(keyPath: "bounds.size.height")
            animation.values = wave.steps.map { $0 * bounds.height }
            animation.duration = wave.duration
            animation.calculationMode = .cubic
            animation.repeatCount = .infinity
            animation.isRemovedOnCompletion = false
            animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
            bar.add(animation, forKey: Self.animationKey)
        }
    }
}
