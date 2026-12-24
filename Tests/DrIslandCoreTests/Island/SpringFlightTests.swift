import CoreGraphics
import Testing
@testable import DrIslandCore

@Suite struct SpringFlightTests {
    @Test func startsWhereItWasLetGoAtTheSpeedOfTheGesture() {
        let flight = SpringFlight(from: CGVector(dx: 300, dy: -80), velocity: CGVector(dx: -600, dy: 200))
        #expect(flight.offset(at: 0) == CGVector(dx: 300, dy: -80))
        let soon = flight.offset(at: 0.0001)
        #expect(abs((soon.dx - 300) / 0.0001 + 600) < 10)
        #expect(abs((soon.dy + 80) / 0.0001 - 200) < 10)
    }

    @Test func arrivesAndStays() {
        let flight = SpringFlight(from: CGVector(dx: 900, dy: 500), velocity: .zero)
        #expect(!flight.isSettled(at: 0.1))
        let settled = stride(from: 0, to: 3, by: 0.01).first { flight.isSettled(at: $0) }
        #expect(settled != nil && settled! < 1.2)
        for time in stride(from: settled ?? 0, to: 3, by: 0.01) {
            let offset = flight.offset(at: time)
            #expect(hypot(offset.dx, offset.dy) < 0.5)
        }
    }

    @Test func barelyOvershoots() {
        let flight = SpringFlight(from: CGVector(dx: 400, dy: 0), velocity: .zero)
        let furthest = stride(from: 0, to: 2, by: 0.005).map { flight.offset(at: $0).dx }.min() ?? 0
        #expect(furthest > -400 * 0.02)
    }

    @Test func violentFlickIsCapped() {
        let flight = SpringFlight(from: .zero, velocity: CGVector(dx: 30_000, dy: 40_000))
        #expect(abs(hypot(flight.velocity.dx, flight.velocity.dy) - SpringFlight.maxSpeed) < 0.001)
        #expect(abs(flight.velocity.dy / flight.velocity.dx - 4.0 / 3) < 0.001)
    }
}
