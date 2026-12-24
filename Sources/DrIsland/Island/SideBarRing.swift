import SwiftUI

/// The border of the bar on a side: an open line from the screen's edge at the top, round the inner side, back to the
/// edge at the bottom, so Claude's usage fills it from the top down. Closed while the bar is held in the air.
struct SideBarRing: Shape {
    let leftEdge: Bool
    var closed = false
    var radius: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        if closed { return Path(roundedRect: rect, cornerRadius: radius) }
        // Drawn for the left edge, and mirrored for the right one.
        func x(_ inset: CGFloat) -> CGFloat { leftEdge ? rect.maxX - inset : rect.minX + inset }
        let edge = leftEdge ? rect.minX : rect.maxX
        var p = Path()
        p.move(to: CGPoint(x: edge, y: rect.minY))
        p.addArc(tangent1End: CGPoint(x: x(0), y: rect.minY), tangent2End: CGPoint(x: x(0), y: rect.midY), radius: radius)
        p.addArc(tangent1End: CGPoint(x: x(0), y: rect.maxY), tangent2End: CGPoint(x: edge, y: rect.maxY), radius: radius)
        p.addLine(to: CGPoint(x: edge, y: rect.maxY))
        return p
    }
}
