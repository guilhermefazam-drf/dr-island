import CoreGraphics
import Foundation

/// The dragged island's way home after it is let go: a damped spring that starts with the speed of the gesture, so the
/// release and the flight are one movement. Worked out from the elapsed time, so a dropped frame never changes the path.
public struct SpringFlight: Equatable, Sendable {
    /// Where it starts and how fast it moves then, both measured from its destination.
    public let start: CGVector
    public let velocity: CGVector
    private let decay: Double
    private let frequency: Double

    /// The gesture's speed is capped: a violent flick must not throw the island past the edge.
    public static let maxSpeed: CGFloat = 2600

    /// - Parameters:
    ///   - response: roughly how long the trip takes, in seconds.
    ///   - damping: under 1; the closer to 1 the less it overshoots.
    public init(from start: CGVector, velocity: CGVector, response: Double = 0.42, damping: Double = 0.86) {
        self.start = start
        let speed = hypot(velocity.dx, velocity.dy), scale = speed > Self.maxSpeed ? Self.maxSpeed / speed : 1
        self.velocity = CGVector(dx: velocity.dx * scale, dy: velocity.dy * scale)
        let natural = 2 * Double.pi / max(response, 0.05), damping = min(max(damping, 0.1), 0.99)
        decay = damping * natural
        frequency = natural * (1 - damping * damping).squareRoot()
    }

    /// How far from its destination it is after `time` seconds.
    public func offset(at time: TimeInterval) -> CGVector {
        CGVector(dx: value(start.dx, velocity.dx, time), dy: value(start.dy, velocity.dy, time))
    }

    /// Less than half a point away, and staying there.
    public func isSettled(at time: TimeInterval) -> Bool {
        let reach = Double(hypot(start.dx, start.dy)) + Double(hypot(velocity.dx, velocity.dy)) / frequency
        return reach * (1 + decay / frequency) * exp(-decay * max(time, 0)) < 0.5
    }

    private func value(_ x: CGFloat, _ v: CGFloat, _ time: TimeInterval) -> CGFloat {
        let t = max(time, 0), x = Double(x), v = Double(v)
        return CGFloat(exp(-decay * t) * (x * cos(frequency * t) + (v + decay * x) / frequency * sin(frequency * t)))
    }
}
