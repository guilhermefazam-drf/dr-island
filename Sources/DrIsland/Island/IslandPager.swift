import SwiftUI

/// Two pages side by side that slide with `progress` (0 = first, 1 = second). With Reduce Motion they cross-fade instead.
struct IslandPager<First: View, Second: View>: View {
    let progress: Double
    let width: CGFloat
    /// The edge both pages hang from: the bar's side (the bottom when the island floats there), so a taller second
    /// page never pushes the first away from the bar.
    var alignment: VerticalAlignment = .top
    @ViewBuilder var first: First
    @ViewBuilder var second: Second
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            ZStack(alignment: Alignment(horizontal: .center, vertical: alignment)) {
                first.opacity(1 - progress).allowsHitTesting(progress < 0.5)
                second.opacity(progress).allowsHitTesting(progress >= 0.5)
            }
            .frame(width: width, alignment: Alignment(horizontal: .center, vertical: alignment))
        } else {
            HStack(alignment: alignment, spacing: 0) {
                first.frame(width: width).allowsHitTesting(progress < 0.5)
                second.frame(width: width).allowsHitTesting(progress >= 0.5)
            }
            .offset(x: -progress * width)
            .frame(width: width, alignment: .leading)
            .clipped()
        }
    }
}
