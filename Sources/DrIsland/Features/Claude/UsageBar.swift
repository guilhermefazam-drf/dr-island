import AppKit
import DrIslandCore
import SwiftUI

/// A progress bar with optional tick marks (for the amber and red limits, or the weekly workdays)
/// and an optional brighter marker (today's weekly allowance).
struct UsageBar: View {
    let fraction: Double
    let color: Color
    var height: CGFloat = 6
    var ticks: [Double] = []
    var marker: Double?
    /// Glides to a new value. Off for a bar that moves a hair every second: gliding would redraw the island half the time.
    var glides = true
    @Environment(\.islandPalette) private var palette

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(palette.text).opacity(0.12))
                Capsule().fill(color).frame(width: max(geo.size.width * min(max(fraction, 0), 1), height))
                    .animation(glides ? .easeOut(duration: 0.5) : nil, value: fraction)
                ForEach(ticks, id: \.self) { tick in
                    Rectangle().fill(Color(palette.base.last!).opacity(0.55)).frame(width: 1.5, height: height)
                        .offset(x: geo.size.width * tick - 0.75)
                }
                if let marker, marker < 1 {
                    Rectangle().fill(Color(palette.text).opacity(0.9)).frame(width: 1.5, height: height)
                        .offset(x: geo.size.width * marker - 0.75)
                }
            }
            .clipShape(Capsule())
        }
        .frame(height: height)
    }
}
