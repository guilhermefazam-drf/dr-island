import CoreGraphics
import Testing
@testable import DrIslandCore

@Suite struct LiquidDragTests {
    @Test func restingIslandIsNotStretched() {
        #expect(LiquidDrag.amount(speed: 0) == 0)
    }

    @Test func fasterDragStretchesMoreButNeverPastTheLimit() {
        let slow = LiquidDrag.amount(speed: 300)
        let fast = LiquidDrag.amount(speed: 2000)
        #expect(slow > 0)
        #expect(fast > slow)
        #expect(LiquidDrag.amount(speed: 1_000_000) <= LiquidDrag.maxStretch)
    }

    @Test func velocityIsDistanceOverTime() {
        let v = LiquidDrag.velocity(delta: CGVector(dx: 12, dy: -4), previous: CGVector(dx: 2, dy: 0), interval: 0.01)
        #expect(abs(v.dx - 1000) < 0.001)
        #expect(abs(v.dy + 400) < 0.001)
        #expect(LiquidDrag.velocity(delta: CGVector(dx: 5, dy: 5), previous: .zero, interval: 0) == .zero)
    }

    @Test func smoothingBlendsTowardsTheNewSample() {
        let s = LiquidDrag.smoothed(CGVector(dx: 100, dy: 0), CGVector(dx: 0, dy: 200), weight: 0.25)
        #expect(abs(s.dx - 75) < 0.001)
        #expect(abs(s.dy - 50) < 0.001)
    }

    @Test func stretchKeepsTheCentreAndTheArea() {
        let c = CGPoint(x: 50, y: 20)
        let t = LiquidDrag.transform(angle: 0, amount: 0.25, about: c)
        #expect(c.applying(t).isNear(c))
        #expect(CGPoint(x: 60, y: 20).applying(t).isNear(CGPoint(x: 62.5, y: 20)))
        #expect(CGPoint(x: 50, y: 30).applying(t).isNear(CGPoint(x: 50, y: 28)))
    }

    @Test func stretchFollowsTheDirectionOfTheDrag() {
        let c = CGPoint(x: 0, y: 0)
        let t = LiquidDrag.transform(angle: .pi / 2, amount: 0.25, about: c)
        #expect(CGPoint(x: 0, y: 10).applying(t).isNear(CGPoint(x: 0, y: 12.5)))
        #expect(CGPoint(x: 10, y: 0).applying(t).isNear(CGPoint(x: 8, y: 0)))
    }

    @Test func negativeAmountSquashes() {
        let t = LiquidDrag.transform(angle: 0, amount: -0.2, about: .zero)
        #expect(CGPoint(x: 10, y: 0).applying(t).isNear(CGPoint(x: 8, y: 0)))
        #expect(CGPoint(x: 0, y: 8).applying(t).isNear(CGPoint(x: 0, y: 10)))
    }

    @Test func noAmountLeavesTheIslandAlone() {
        #expect(LiquidDrag.transform(angle: 1.2, amount: 0, about: CGPoint(x: 3, y: 4)).isIdentityish)
    }

    @Test func landingFlattensAgainstTheEdge() {
        #expect(LiquidDrag.landingAngle(for: .top) == .pi / 2)
        #expect(LiquidDrag.landingAngle(for: .bottom) == .pi / 2)
        #expect(LiquidDrag.landingAngle(for: nil) == .pi / 2)
        #expect(LiquidDrag.landingAngle(for: .left) == 0)
        #expect(LiquidDrag.landingAngle(for: .right) == 0)
        #expect(LiquidDrag.landingSquash < 0)
    }
}

private extension CGPoint {
    func isNear(_ other: CGPoint) -> Bool { abs(x - other.x) < 0.001 && abs(y - other.y) < 0.001 }
}

private extension CGAffineTransform {
    var isIdentityish: Bool {
        abs(a - 1) < 1e-9 && abs(b) < 1e-9 && abs(c) < 1e-9 && abs(d - 1) < 1e-9 && abs(tx) < 1e-9 && abs(ty) < 1e-9
    }
}
