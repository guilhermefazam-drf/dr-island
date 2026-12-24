import DrIslandCore
import SwiftUI

/// Bends the closed island (`LiquidDrag`): `stretch` gives under the drag and `lift` makes it a little bigger while it is
/// held. Both animate, so springs carry on from wherever they are. `centreY` is where the closed island sits in this view
/// (nil = its middle).
struct LiquidEffect: GeometryEffect {
    var stretch: CGFloat
    var lift: CGFloat
    var centreY: CGFloat?

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(stretch, lift) }
        set { stretch = newValue.first; lift = newValue.second }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let centre = CGPoint(x: size.width / 2, y: centreY ?? size.height / 2)
        return ProjectionTransform(LiquidDrag.transform(stretch: stretch, lift: lift, about: centre))
    }
}
