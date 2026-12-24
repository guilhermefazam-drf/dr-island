import CoreGraphics
import Testing
@testable import DrIslandCore

@Suite struct LiquidDragTests {
    @Test func restingIslandIsNotStretched() {
        #expect(LiquidDrag.amount(speed: 0) == 0)
        #expect(LiquidDrag.stretch(velocity: .zero) == 0)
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

    @Test func stretchesTheWayItMoves() {
        #expect(LiquidDrag.stretch(velocity: CGVector(dx: 2000, dy: 0)) > 0.05)
        #expect(LiquidDrag.stretch(velocity: CGVector(dx: 0, dy: 2000)) < -0.05)
        #expect(LiquidDrag.stretch(velocity: CGVector(dx: -900, dy: 0)) == LiquidDrag.stretch(velocity: CGVector(dx: 900, dy: 0)))
    }

    @Test func diagonalDragKeepsTheShape() {
        #expect(abs(LiquidDrag.stretch(velocity: CGVector(dx: 1500, dy: -1500))) < 1e-9)
    }

    @Test func stretchKeepsTheCentreAndTheArea() {
        let c = CGPoint(x: 50, y: 20)
        let t = LiquidDrag.transform(stretch: 0.25, about: c)
        #expect(c.applying(t).isNear(c))
        #expect(CGPoint(x: 60, y: 30).applying(t).isNear(CGPoint(x: 62.5, y: 28)))
        #expect(t.b == 0 && t.c == 0)
    }

    @Test func liftGrowsItEvenly() {
        let t = LiquidDrag.transform(stretch: 0, lift: 1.1, about: CGPoint(x: 10, y: 10))
        #expect(CGPoint(x: 20, y: 0).applying(t).isNear(CGPoint(x: 21, y: -1)))
    }

    @Test func atRestTheIslandIsLeftAlone() {
        #expect(LiquidDrag.transform(stretch: 0, about: CGPoint(x: 3, y: 4)).isIdentity)
    }

    @Test func landingFlattensAgainstTheEdge() {
        #expect(LiquidDrag.landing(on: .top, speed: 900) > 0)
        #expect(LiquidDrag.landing(on: nil, speed: 900) == LiquidDrag.landing(on: .bottom, speed: 900))
        #expect(LiquidDrag.landing(on: .left, speed: 900) < 0)
        #expect(LiquidDrag.landing(on: .right, speed: 0) == 0)
        #expect(LiquidDrag.landing(on: .top, speed: 1_000_000) == LiquidDrag.maxLandingSquash)
    }

    @Test func flickCarriesTheDropOn() {
        let drop = CGPoint(x: 100, y: 100)
        #expect(LiquidDrag.projected(drop, velocity: .zero) == drop)
        #expect(LiquidDrag.projected(drop, velocity: CGVector(dx: 1000, dy: -500)).isNear(CGPoint(x: 220, y: 40)))
    }
}

private extension CGPoint {
    func isNear(_ other: CGPoint) -> Bool { abs(x - other.x) < 0.001 && abs(y - other.y) < 0.001 }
}
