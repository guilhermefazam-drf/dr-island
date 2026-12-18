import DrIslandCore
import SwiftUI

/// Stretches the closed island like a drop of liquid (`LiquidDrag`): only `amount` animates, so a spring back to 0
/// overshoots into a squash and wobbles. `centreY` is where the closed island sits in this view (nil = its middle).
struct LiquidEffect: GeometryEffect {
    var angle: CGFloat
    var amount: CGFloat
    var centreY: CGFloat?

    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let centre = CGPoint(x: size.width / 2, y: centreY ?? size.height / 2)
        return ProjectionTransform(LiquidDrag.transform(angle: angle, amount: amount, about: centre))
    }
}
