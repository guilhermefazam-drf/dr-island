import CoreGraphics
import Foundation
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
        #expect(
            IslandPlacement(edge: .top, x: 0.8).panelFrame(screen: screen, visible: visible, height: 500)
                == CGRect(x: 0, y: 400, width: 1440, height: 500))
        #expect(
            IslandPlacement(edge: .bottom, x: 0.8).panelFrame(screen: screen, visible: visible, height: 500)
                == CGRect(x: 0, y: 70, width: 1440, height: 500))
    }
    @Test func barRectSitsOnItsEdge() {
        // At the bottom it floats `bottomGap` above the Dock, so its border is not cut by the panel's edge.
        #expect(
            IslandPlacement(edge: .bottom, x: 0.5).barRect(screen: screen, visible: visible, barHeight: 24)
                == CGRect(x: 560, y: 70 + IslandPlacement.bottomGap, width: 320, height: 24))
        #expect(IslandPlacement.bottomGap == 6)
    }
    @Test func stripShiftsInsideTheScreen() {
        #expect(IslandPlacement.stripCentreX(stripWidth: 1200, barCentreX: 1300, screen: screen) == CGFloat(1440 - 12 - 600))
        #expect(IslandPlacement.stripCentreX(stripWidth: 400, barCentreX: 1000, screen: screen) == 1000)
        #expect(IslandPlacement.stripCentreX(stripWidth: 3000, barCentreX: 100, screen: screen) == 720)
    }
    @Test func notchScreenKeepsStoredPlacement() {
        let p = IslandPlacement(edge: .bottom, x: 0.2)
        #expect(IslandPlacement.effective(stored: p, override: nil) == p)
        #expect(IslandPlacement.effective(stored: nil, override: nil) == nil)
        #expect(IslandPlacement.effective(stored: nil, override: p) == p)  // snapshots force it everywhere
    }
    @Test func droppingOnTheNotchGoesBackIntoIt() {
        let notch = CGRect(x: 620, y: 868, width: 200, height: 32)
        // The bar would be partly hidden behind the camera cut-out: back into the notch.
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 900, y: 890), screen: screen, visible: visible, notch: notch) == nil)
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 1200, y: 890), screen: screen, visible: visible, notch: notch)?.edge == .top)
        // Away from the top the notch does not matter.
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 720, y: 10), screen: screen, visible: visible, notch: notch)?.edge == .bottom)
        // Without a notch the same drop stays at the top.
        #expect(IslandPlacement.snap(dropCentre: CGPoint(x: 900, y: 890), screen: screen, visible: visible, notch: nil)?.edge == .top)
    }
    @Test func notchIslandDragsOnlyWithCommand() {
        #expect(!IslandPlacement.canDrag(inNotch: true, commandHeld: false))
        #expect(IslandPlacement.canDrag(inNotch: true, commandHeld: true))
        #expect(IslandPlacement.canDrag(inNotch: false, commandHeld: false))
    }
    @Test func notchIslandOpensOnHoverAtOnce() {
        #expect(IslandPlacement.hoverOpen(inNotch: true, commandHeld: false) == .now)
        #expect(IslandPlacement.hoverOpen(inNotch: true, commandHeld: true) == .never)  // ⌘ held: about to drag it out
        #expect(IslandPlacement.hoverOpen(inNotch: false, commandHeld: false) == .afterRest)
        #expect(IslandPlacement.hoverOpen(inNotch: false, commandHeld: true) == .afterRest)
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
        #expect(
            IslandPlacement(edge: .left, x: 0.5).panelFrame(screen: screen, visible: visible, height: 500, sideWidth: width)
                == CGRect(x: 0, y: 70, width: width, height: 805))
        #expect(
            IslandPlacement(edge: .right, x: 0.5).panelFrame(screen: screen, visible: visible, height: 500, sideWidth: width)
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

    // MARK: Final review fixes

    @Test func sideEdgesAvoidASideDock() {
        // Dock on the left: the visible frame starts 80 pt in. The side bar and panel sit against it, not under the Dock.
        let docked = CGRect(x: 80, y: 0, width: 1360, height: 875)
        let bar = IslandPlacement(edge: .left, x: 0.5).barRect(screen: screen, visible: docked, barHeight: 24)
        #expect(bar.minX == 80)
        #expect(IslandPlacement(edge: .left, x: 0.5).panelFrame(screen: screen, visible: docked, height: 0, sideWidth: 480).minX == 80)
        let right = CGRect(x: 0, y: 0, width: 1360, height: 875)
        #expect(IslandPlacement(edge: .right, x: 0.5).barRect(screen: screen, visible: right, barHeight: 24).maxX == 1360)
        #expect(IslandPlacement(edge: .right, x: 0.5).panelFrame(screen: screen, visible: right, height: 0, sideWidth: 480).maxX == 1360)
    }
    @Test func sideOpenAreaIsTheCardAndTheBar() {
        // Left side, bar level with y 500, a 300 pt card: the open area is the bar plus the card beside it, not the column.
        let p = IslandPlacement(edge: .left, x: Double((500 - 70) / 805.0))
        let area = p.sideOpenRect(screen: screen, visible: visible, cardSize: CGSize(width: 400, height: 300))
        #expect(area.minX == 0)
        #expect(area.maxX == CGFloat(44 + 12 + 400))
        #expect(abs(area.midY - 500) < 0.001)
        #expect(area.height == 300)
    }
    @Test func hoverWaitsForThePointerToRest() {
        var hover = RestingHover(delay: 0.4)
        let t0 = Date(timeIntervalSinceReferenceDate: 0)
        hover.moved(at: t0)
        hover.moved(at: t0.addingTimeInterval(0.3))
        hover.moved(at: t0.addingTimeInterval(0.6))
        #expect(!hover.isResting(at: t0.addingTimeInterval(0.7)))  // 1 s after entering, but it kept moving
        #expect(hover.isResting(at: t0.addingTimeInterval(1.0)))
        hover.reset()
        #expect(!hover.isResting(at: t0.addingTimeInterval(5)))
    }
    @Test func notchIslandIgnoresVisibleFrameChanges() {
        let dockMoved = CGRect(x: 0, y: 90, width: 1440, height: 785)
        // Centred (no placement): a Dock change must not rebuild the island.
        #expect(
            !IslandPlacement.needsRebuild(
                screen: screen, visible: visible, placement: nil,
                newScreen: screen, newVisible: dockMoved, newPlacement: nil))
        // Off-centre the visible frame places the bar, so it does.
        let p = IslandPlacement(edge: .bottom, x: 0.3)
        #expect(
            IslandPlacement.needsRebuild(
                screen: screen, visible: visible, placement: p,
                newScreen: screen, newVisible: dockMoved, newPlacement: p))
        #expect(
            IslandPlacement.needsRebuild(
                screen: screen, visible: visible, placement: nil,
                newScreen: screen, newVisible: visible, newPlacement: p))
        #expect(
            !IslandPlacement.needsRebuild(
                screen: screen, visible: visible, placement: p,
                newScreen: screen, newVisible: visible, newPlacement: p))
    }
}
