import CoreGraphics
import Foundation

/// The "liquid" look of the island while it is dragged: it stretches along the way it moves (narrowing across, so
/// its area stays the same), springs back with a wobble when the pointer stops, and squashes against the edge it
/// lands on.
public enum LiquidDrag {
    /// The most a fast drag stretches the island: 0.35 = 35 % longer along the drag.
    public static let maxStretch: CGFloat = 0.35
    /// Speed (pt/s) at which the stretch is about two thirds of the way to `maxStretch`.
    public static let speedScale: CGFloat = 1400
    /// How flat the island lands against its edge (negative = squashed) before it wobbles back.
    public static let landingSquash: CGFloat = -0.2

    /// How much to stretch for a drag speed: 0 at rest, easing towards `maxStretch`.
    public static func amount(speed: CGFloat) -> CGFloat {
        guard speed > 0 else { return 0 }
        return maxStretch * (1 - exp(-speed / speedScale))
    }

    /// The pointer's velocity between two drag readings (each a total offset from where the drag started).
    public static func velocity(delta: CGVector, previous: CGVector, interval: TimeInterval) -> CGVector {
        guard interval > 0 else { return .zero }
        let t = CGFloat(interval)
        return CGVector(dx: (delta.dx - previous.dx) / t, dy: (delta.dy - previous.dy) / t)
    }

    /// Blends a new velocity sample into the running one, so a jittery mouse does not make the island shiver.
    public static func smoothed(_ previous: CGVector, _ sample: CGVector, weight: CGFloat = 0.35) -> CGVector {
        CGVector(dx: previous.dx + (sample.dx - previous.dx) * weight, dy: previous.dy + (sample.dy - previous.dy) * weight)
    }

    /// Stretches by `1 + amount` along `angle` (radians, view coordinates) and by its inverse across it, about `centre`.
    public static func transform(angle: CGFloat, amount: CGFloat, about centre: CGPoint) -> CGAffineTransform {
        guard amount != 0 else { return .identity }
        let s = max(1 + amount, 0.5)
        return CGAffineTransform(translationX: -centre.x, y: -centre.y)
            .concatenating(CGAffineTransform(rotationAngle: -angle))
            .concatenating(CGAffineTransform(scaleX: s, y: 1 / s))
            .concatenating(CGAffineTransform(rotationAngle: angle))
            .concatenating(CGAffineTransform(translationX: centre.x, y: centre.y))
    }

    /// The axis the island squashes along when it lands: vertical against the top or bottom, horizontal on a side.
    public static func landingAngle(for edge: IslandPlacement.Edge?) -> CGFloat {
        switch edge {
        case .left, .right: 0
        case .top, .bottom, nil: .pi / 2
        }
    }
}
