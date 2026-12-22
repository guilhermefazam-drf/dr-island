import SwiftUI

/// Liquid Glass for the expanded island's body (macOS 26+). The collar under the notch stays black and fades into
/// the glass, so the island still blends with the physical notch; a light dark tint keeps the light text readable on most
/// wallpaper.
struct IslandGlass: View {
    /// Height of the black band under the notch.
    let collarHeight: CGFloat

    static var isAvailable: Bool {
        if #available(macOS 26, *) { true } else { false }
    }

    var body: some View {
        if #available(macOS 26, *) {
            ZStack(alignment: .top) {
                Color.clear.glassEffect(.regular.tint(Color.black.opacity(0.18)), in: .rect)
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: collarHeight / (collarHeight + 18)),
                        .init(color: .black.opacity(0), location: 1),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: collarHeight + 18)
            }
        }
    }
}
