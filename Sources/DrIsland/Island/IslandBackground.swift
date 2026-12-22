import DrIslandCore
import SwiftUI

/// The expanded island's fill: Liquid Glass when it is on (macOS 26+, not with Reduce Transparency), otherwise the
/// theme's base (flat or a top-to-bottom gradient) and, when the collar differs from the base, a band of that colour
/// under the physical notch so the island still blends with it.
struct IslandBackground: View {
    let palette: IslandPalette
    /// Height of the collar band: the notch strip plus the gap above the content.
    let collarHeight: CGFloat
    let reduceTransparency: Bool
    var glass = false

    var body: some View {
        if glass && !reduceTransparency && IslandGlass.isAvailable {
            IslandGlass(collarHeight: collarHeight)
        } else {
            solid
        }
    }

    private var solid: some View {
        ZStack(alignment: .top) {
            if palette.base.count > 1 {
                LinearGradient(colors: palette.base.map { Color($0) }, startPoint: .top, endPoint: .bottom)
            } else {
                Color(palette.base.last ?? palette.collar)
            }
            if palette.collar != palette.base.first {
                Color(palette.collar).frame(height: collarHeight)
            }
        }
    }
}
