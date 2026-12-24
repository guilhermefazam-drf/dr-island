import AppKit
import QuartzCore

/// Calls back on every frame of the window's screen with the time since the first one, until it is stopped. Used to move
/// the panel itself, which neither SwiftUI nor Core Animation can animate with a spring.
@MainActor
final class DisplayTicker: NSObject {
    private let onFrame: (TimeInterval) -> Void
    private var link: CADisplayLink?
    private var start: CFTimeInterval?

    init(window: NSWindow, onFrame: @escaping (TimeInterval) -> Void) {
        self.onFrame = onFrame
        super.init()
        let link = window.displayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    /// The link keeps its target alive, so it has to be stopped for the ticker to go away.
    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        let start = start ?? link.targetTimestamp
        self.start = start
        onFrame(link.targetTimestamp - start)
    }
}
