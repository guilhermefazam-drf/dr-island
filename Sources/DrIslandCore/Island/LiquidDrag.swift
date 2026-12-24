import CoreGraphics
import Foundation

/// How the closed island gives while it is dragged: it stretches a little along the way it moves (narrowing across, so
/// its area stays the same) and presses softly against the edge it lands on.
///
/// The stretch is one number: positive is wider and flatter, negative narrower and taller. It never slants: on a shape as
/// long as the bar even a slight slant reads as the island turning over, so a diagonal drag hardly stretches it.
public enum LiquidDrag {
    /// The most a fast drag stretches the island: 0.12 = 12 % longer along the drag.
    public static let maxStretch: CGFloat = 0.12
    /// Speed (pt/s) at which the stretch is about two thirds of the way to `maxStretch`.
    public static let speedScale: CGFloat = 1600
    /// The most the island flattens against the edge it lands on, and the speed at which it does.
    public static let maxLandingSquash: CGFloat = 0.07
    public static let landingSpeed: CGFloat = 1800
    /// How far ahead of the release the island is headed: a flick carries it on, a slow drop stays where it was let go.
    public static let projection: TimeInterval = 0.12

    /// How much to stretch for a drag speed: 0 at rest, easing towards `maxStretch`.
    public static func amount(speed: CGFloat) -> CGFloat {
        guard speed > 0 else { return 0 }
        return maxStretch * (1 - exp(-speed / speedScale))
    }

    /// The stretch for a drag velocity: wider when it moves sideways, taller when it moves up or down.
    public static func stretch(velocity: CGVector) -> CGFloat {
        let speed = hypot(velocity.dx, velocity.dy)
        guard speed > 0 else { return 0 }
        return amount(speed: speed) * (velocity.dx * velocity.dx - velocity.dy * velocity.dy) / (speed * speed)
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

    /// Where a release at `point` is headed.
    public static func projected(_ point: CGPoint, velocity: CGVector) -> CGPoint {
        CGPoint(x: point.x + velocity.dx * CGFloat(projection), y: point.y + velocity.dy * CGFloat(projection))
    }

    /// How the island flattens on reaching `edge` (nil = the top centre), more the faster it arrives.
    public static func landing(on edge: IslandPlacement.Edge?, speed: CGFloat) -> CGFloat {
        let squash = maxLandingSquash * min(max(speed, 0) / landingSpeed, 1)
        return edge == .left || edge == .right ? -squash : squash
    }

    /// Stretches (keeping the area) and scales by `lift`, about `centre`.
    public static func transform(stretch: CGFloat, lift: CGFloat = 1, about centre: CGPoint) -> CGAffineTransform {
        guard stretch != 0 || lift != 1 else { return .identity }
        let wide = max(1 + stretch, 0.5)
        return CGAffineTransform(translationX: -centre.x, y: -centre.y)
            .concatenating(CGAffineTransform(scaleX: wide * lift, y: lift / wide))
            .concatenating(CGAffineTransform(translationX: centre.x, y: centre.y))
    }
}
