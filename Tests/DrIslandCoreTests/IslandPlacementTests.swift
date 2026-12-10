import Foundation
import CoreGraphics
import Testing
@testable import DrIslandCore

@Suite struct IslandPlacementTests {
    let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)
    let visible = CGRect(x: 0, y: 70, width: 1440, height: 805)

    @Test func dropInUpperHalfSnapsToTop() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 1200, y: 700), screen: screen) == IslandPlacement(edge: .top, x: 1200.0 / 1440))
    }
    @Test func dropInLowerHalfSnapsToBottom() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 300, y: 100), screen: screen)?.edge == .bottom)
    }
    @Test func dropNearTopCentreIsCentre() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 730, y: 880), screen: screen) == nil)
    }
    @Test func bottomCentreIsNotCentre() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 720, y: 20), screen: screen)?.isCentred == false)
    }
    @Test func snapOutsideScreenClampsToOwnScreen() {
        let p = IslandPlacement.snap(dropCentre: CGPoint(x: 2000, y: 1200), screen: screen)
        #expect(p == IslandPlacement(edge: .top, x: (1440 - 160) / 1440.0))
    }
    @Test func barCentreFollowsFractionAcrossResolutions() {
        let p = IslandPlacement(edge: .top, x: 0.75)
        #expect(p.barCentreX(in: screen) == 1080)
        #expect(p.barCentreX(in: CGRect(x: 1440, y: 0, width: 1920, height: 1080)) == CGFloat(1440 + 1440))
    }
    @Test func barCentreClampsWhenScreenShrinks() {
        #expect(IslandPlacement(edge: .top, x: 0.99).barCentreX(in: CGRect(x: 0, y: 0, width: 800, height: 600)) == CGFloat(800 - 160))
        #expect(IslandPlacement(edge: .top, x: 0.3).barCentreX(in: CGRect(x: 0, y: 0, width: 300, height: 600)) == 150)
    }
    @Test func panelFrameIsFullWidthAtTheChosenEdge() {
        #expect(IslandPlacement(edge: .top, x: 0.8).panelFrame(screen: screen, visible: visible, height: 500) == CGRect(x: 0, y: 400, width: 1440, height: 500))
        #expect(IslandPlacement(edge: .bottom, x: 0.8).panelFrame(screen: screen, visible: visible, height: 500) == CGRect(x: 0, y: 70, width: 1440, height: 500))
    }
    @Test func barRectSitsOnItsEdge() {
        // At the bottom it floats `bottomGap` above the Dock, so its border is not cut by the panel's edge.
        #expect(IslandPlacement(edge: .bottom, x: 0.5).barRect(screen: screen, visible: visible, barHeight: 24) == CGRect(x: 560, y: 70 + IslandPlacement.bottomGap, width: 320, height: 24))
        #expect(IslandPlacement.bottomGap == 6)
    }
    @Test func stripShiftsInsideTheScreen() {
        #expect(IslandPlacement.stripCentreX(stripWidth: 1200, barCentreX: 1300, screen: screen) == CGFloat(1440 - 12 - 600))
        #expect(IslandPlacement.stripCentreX(stripWidth: 400, barCentreX: 1000, screen: screen) == 1000)
        #expect(IslandPlacement.stripCentreX(stripWidth: 3000, barCentreX: 100, screen: screen) == 720)
    }
    @Test func notchScreenIgnoresStoredPlacement() {
        let p = IslandPlacement(edge: .bottom, x: 0.2)
        #expect(IslandPlacement.effective(stored: p, hasNotch: true, override: nil) == nil)
        #expect(IslandPlacement.effective(stored: p, hasNotch: false, override: nil) == p)
        #expect(IslandPlacement.effective(stored: nil, hasNotch: true, override: p) == p)   // snapshots force it everywhere
    }
    @Test func smallMovesAreClicks() {
        #expect(!IslandPlacement.isDrag(from: .zero, to: CGPoint(x: 3, y: 2)))
        #expect(IslandPlacement.isDrag(from: .zero, to: CGPoint(x: 4, y: 0)))
    }
    @Test func labelsByThirds() {
        #expect(IslandPlacement(edge: .top, x: 0.1).label == "Em cima, à esquerda")
        #expect(IslandPlacement(edge: .bottom, x: 0.5).label == "Em baixo, ao centro")
        #expect(IslandPlacement(edge: .top, x: 0.9).label == "Em cima, à direita")
    }
    @Test func parsesTheDebugOverride() {
        #expect(IslandPlacement.parse("bottom:0.2") == IslandPlacement(edge: .bottom, x: 0.2))
        #expect(IslandPlacement.parse("lado:2") == nil)
    }
    @Test func placementsRoundTripAndCentreRemoves() {
        let map = IslandPlacements.setting(IslandPlacement(edge: .top, x: 0.9), for: "A", in: [:])
        #expect(IslandPlacements.decode(IslandPlacements.encode(map)) == map)
        #expect(IslandPlacements.setting(IslandPlacement(edge: .top, x: 0.5), for: "A", in: map).isEmpty)
        #expect(IslandPlacements.setting(nil, for: "A", in: map).isEmpty)
        #expect(IslandPlacements.decode("{oops").isEmpty)
    }

    // MARK: Sides

    @Test func dropNearLeftEdgeSnapsLeft() {
        // 40 pt from the left, far from the top and the bottom: the left side, at that height in the visible frame.
        let p = IslandPlacement.snap(dropCentre: CGPoint(x: 40, y: 500), screen: screen, visible: visible)
        #expect(p?.edge == .left)
        #expect(p?.isSide == true)
        #expect(abs((p?.x ?? 0) - Double((500 - 70) / 805.0)) < 0.0001)
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 1420, y: 300), screen: screen, visible: visible)?.edge == .right)
    }
    @Test func cornerTiesGoToTopOrBottom() {
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 0, y: 900), screen: screen, visible: visible)?.edge == .top)
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 1440, y: 0), screen: screen, visible: visible)?.edge == .bottom)
    }
    @Test func sideBarClampsInsideVisibleFrame() {
        let size = IslandPlacement.sideBarSize
        #expect(size == CGSize(width: 44, height: 220))
        let high = IslandPlacement(edge: .left, x: 1).barRect(screen: screen, visible: visible, barHeight: 24)
        #expect(high == CGRect(x: 0, y: visible.maxY - 12 - 220, width: 44, height: 220))
        let low = IslandPlacement(edge: .right, x: 0).barRect(screen: screen, visible: visible, barHeight: 24)
        #expect(low == CGRect(x: 1440 - 44, y: visible.minY + 12, width: 44, height: 220))
    }
    @Test func sidePanelFrameHugsTheEdge() {
        let width = IslandPlacement.sidePanelWidth(columnWidth: 400)
        #expect(width == CGFloat(400 + 44 + 36))
        #expect(IslandPlacement(edge: .left, x: 0.5).panelFrame(screen: screen, visible: visible, height: 500, sideWidth: width)
                == CGRect(x: 0, y: 70, width: width, height: 805))
        #expect(IslandPlacement(edge: .right, x: 0.5).panelFrame(screen: screen, visible: visible, height: 500, sideWidth: width)
                == CGRect(x: 1440 - width, y: 70, width: width, height: 805))
    }
    @Test func sideCardShiftsInsideVisibleFrame() {
        #expect(IslandPlacement.sideCardY(cardHeight: 300, barCentreY: 500, visible: visible) == 500)
        #expect(IslandPlacement.sideCardY(cardHeight: 300, barCentreY: 860, visible: visible) == visible.maxY - 12 - 150)
        #expect(IslandPlacement.sideCardY(cardHeight: 300, barCentreY: 80, visible: visible) == visible.minY + 12 + 150)
        #expect(IslandPlacement.sideCardY(cardHeight: 2000, barCentreY: 80, visible: visible) == visible.midY)
    }
    @Test func sideLabels() {
        #expect(IslandPlacement(edge: .left, x: 0.9).label == "À esquerda, em cima")
        #expect(IslandPlacement(edge: .right, x: 0.5).label == "À direita, ao meio")
        #expect(IslandPlacement(edge: .left, x: 0.1).label == "À esquerda, em baixo")
        #expect(IslandPlacement.parse("right:0.7") == IslandPlacement(edge: .right, x: 0.7))
        #expect(IslandPlacement(edge: .left, x: 0.5).isCentred == false)
    }
}
