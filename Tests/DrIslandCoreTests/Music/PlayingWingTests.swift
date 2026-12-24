import CoreGraphics
import Testing

@testable import DrIslandCore

@Suite struct PlayingWingTests {
    @Test func theButtonFitsTheNotch() {
        for height in [24.0, 30, 32, 38, 60] as [CGFloat] {
            let side = PlayingWing.button(notchHeight: height)
            #expect(side <= height && side >= 16 && side <= 26)
            #expect(PlayingWing.width(notchHeight: height) < 90)
        }
    }

    @Test func theWingTakesClicksAndTheNotchOpensTheIsland() {
        let screen = CGRect(x: 0, y: 0, width: 1500, height: 1000)
        let metrics = NotchMetrics(width: 200, height: 38, hasNotch: true)
        let wing = NotchGeometry.wingRect(screenFrame: screen, metrics: metrics, width: 120)
        #expect(wing.minX == 530 && wing.maxX == 650)
        #expect(wing.contains(CGPoint(x: 560, y: 999)) && wing.contains(CGPoint(x: 560, y: 1000)))
        #expect(!wing.contains(CGPoint(x: 560, y: 950)) && !wing.contains(CGPoint(x: 700, y: 999)))
        #expect(NotchGeometry.wingRect(screenFrame: screen, metrics: metrics, width: 0).isEmpty)
        #expect(NotchGeometry.hotRect(screenFrame: screen, metrics: metrics).contains(CGPoint(x: 700, y: 1000)))
    }
}
