import DrIslandCore
import SwiftUI

/// Open "U" hugging the outside of the notch, from the top-left edge, round the bottom, to the top-right edge.
struct NotchRing: Shape {
    var cornerRadius: CGFloat
    var inset: CGFloat
    /// A whole rounded rectangle (the bar floating at the bottom), from the top-left corner round.
    var closed = false

    func path(in rect: CGRect) -> Path {
        let x0 = rect.minX + inset
        let x1 = rect.maxX - inset
        let yb = rect.maxY - inset
        let r = max(0, min(cornerRadius, (x1 - x0) / 2, yb - rect.minY))
        if closed {
            let y0 = rect.minY + inset
            let rc = max(0, min(cornerRadius, (x1 - x0) / 2, (yb - y0) / 2))
            var p = Path()
            p.move(to: CGPoint(x: x0, y: y0 + rc))
            p.addLine(to: CGPoint(x: x0, y: yb - rc))
            p.addRelativeArc(center: CGPoint(x: x0 + rc, y: yb - rc), radius: rc, startAngle: .degrees(180), delta: .degrees(-90))
            p.addLine(to: CGPoint(x: x1 - rc, y: yb))
            p.addRelativeArc(center: CGPoint(x: x1 - rc, y: yb - rc), radius: rc, startAngle: .degrees(90), delta: .degrees(-90))
            p.addLine(to: CGPoint(x: x1, y: y0 + rc))
            p.addRelativeArc(center: CGPoint(x: x1 - rc, y: y0 + rc), radius: rc, startAngle: .degrees(0), delta: .degrees(-90))
            p.addLine(to: CGPoint(x: x0 + rc, y: y0))
            p.addRelativeArc(center: CGPoint(x: x0 + rc, y: y0 + rc), radius: rc, startAngle: .degrees(270), delta: .degrees(-90))
            return p
        }
        var p = Path()
        p.move(to: CGPoint(x: x0, y: rect.minY))
        p.addLine(to: CGPoint(x: x0, y: yb - r))
        p.addRelativeArc(center: CGPoint(x: x0 + r, y: yb - r), radius: r, startAngle: .degrees(180), delta: .degrees(-90))
        p.addLine(to: CGPoint(x: x1 - r, y: yb))
        p.addRelativeArc(center: CGPoint(x: x1 - r, y: yb - r), radius: r, startAngle: .degrees(90), delta: .degrees(-90))
        p.addLine(to: CGPoint(x: x1, y: rect.minY))
        return p
    }
}
