import AppKit
import SwiftUI

/// The closed island's border colours, flowing slowly from left to right for as long as the border shows. Core Animation
/// moves them, not SwiftUI, so the app does no work per frame. The caller masks it to the border.
struct FlowingGradient: NSViewRepresentable {
    let colors: [Color]
    let moves: Bool

    func makeNSView(context: Context) -> FlowingGradientView { FlowingGradientView() }

    func updateNSView(_ view: FlowingGradientView, context: Context) {
        view.update(colors: colors.map { NSColor($0).cgColor }, moves: moves, breathes: false)
    }
}

class FlowingGradientView: NSView {
    private static let flowKey = "flow", breathKey = "breath"
    private static let flowTime: CFTimeInterval = 7, breathTime: CFTimeInterval = 2.4

    private let gradient = CAGradientLayer()
    private var moves = false, breathes = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        // Twice the view's width and two rounds of the colours: moving it by one width lands on the same picture.
        gradient.startPoint = CGPoint(x: -1, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
        layer?.addSublayer(gradient)
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = bounds
        CATransaction.commit()
    }

    /// `breathes`: it also swells and fades a little (the halo).
    func update(colors: [CGColor], moves: Bool, breathes: Bool) {
        self.moves = moves
        self.breathes = breathes
        let round = colors + colors.dropFirst().dropLast().reversed()
        gradient.colors = round + round + colors.prefix(1)
        animate()
    }

    // Leaving a window drops the animations, so they start again on arriving in one.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        animate()
    }

    private func animate() {
        guard window != nil else { return gradient.removeAllAnimations() }
        guard moves else {
            // It may be fading out: stopping only afterwards keeps the colours from jumping back while it can still be seen.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
                MainActor.assumeIsolated { if let self, !self.moves { self.gradient.removeAllAnimations() } }
            }
            return
        }
        if gradient.animation(forKey: Self.flowKey) == nil {
            let start = CABasicAnimation(keyPath: "startPoint"), end = CABasicAnimation(keyPath: "endPoint")
            start.toValue = CGPoint(x: 0, y: 0.5)
            end.toValue = CGPoint(x: 2, y: 0.5)
            let flow = CAAnimationGroup()
            flow.animations = [start, end]
            add(flow, duration: Self.flowTime, key: Self.flowKey)
        }
        if breathes, gradient.animation(forKey: Self.breathKey) == nil {
            let breath = CABasicAnimation(keyPath: "opacity")
            breath.fromValue = 0.55
            breath.toValue = 1
            breath.autoreverses = true
            breath.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            add(breath, duration: Self.breathTime, key: Self.breathKey)
        }
    }

    private func add(_ animation: CAAnimation, duration: CFTimeInterval, key: String) {
        animation.duration = duration
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        // Slow and soft: more frames would only cost battery.
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
        gradient.add(animation, forKey: key)
    }
}
