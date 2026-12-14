import SwiftUI

/// The two concave corners that join the island's top edge to the top of the screen, like the MacBook notch's own:
/// a quarter circle cut out of a small square just outside each top corner. Drawn in the same frame as `IslandShape`
/// (and from the same progress), so they follow its top edge as it opens; they reach `radius` past each side.
struct IslandShoulders: Shape {
    var widthProgress: CGFloat
    var heightProgress: CGFloat
    var notchWidth: CGFloat
    var funnel = false
    var collapsedRadius: CGFloat = 6
    var expandedRadius: CGFloat = 12

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(widthProgress, heightProgress) }
        set { widthProgress = newValue.first; heightProgress = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let width = IslandShape.topWidth(in: rect, widthProgress: widthProgress, notchWidth: notchWidth, funnel: funnel)
        let r = collapsedRadius + (expandedRadius - collapsedRadius) * min(max(heightProgress, 0), 1)
        let left = rect.midX - width / 2, right = rect.midX + width / 2, top = rect.minY
        var p = Path()
        // Left: from the screen edge out at `left - r`, along the top to the island, down its side, then the curve back.
        p.move(to: CGPoint(x: left - r, y: top))
        p.addLine(to: CGPoint(x: left, y: top))
        p.addLine(to: CGPoint(x: left, y: top + r))
        p.addQuadCurve(to: CGPoint(x: left - r, y: top), control: CGPoint(x: left, y: top))
        p.closeSubpath()
        p.move(to: CGPoint(x: right + r, y: top))
        p.addLine(to: CGPoint(x: right, y: top))
        p.addLine(to: CGPoint(x: right, y: top + r))
        p.addQuadCurve(to: CGPoint(x: right + r, y: top), control: CGPoint(x: right, y: top))
        p.closeSubpath()
        return p
    }
}
