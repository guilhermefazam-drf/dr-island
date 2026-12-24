import DrIslandCore
import SwiftUI

/// The two dots under the island: which page it is on, and a way to change it without a touchpad.
struct IslandPageDots: View {
    let page: IslandPage
    let select: (IslandPage) -> Void
    @Environment(\.islandPalette) private var palette

    var body: some View {
        HStack(spacing: 0) {
            ForEach(IslandPage.allCases, id: \.self) { candidate in
                Button {
                    select(candidate)
                } label: {
                    Circle()
                        .fill(Color(palette.text).opacity(candidate == page ? 0.8 : 0.25))
                        .frame(width: 5, height: 5)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Página \(candidate.rawValue + 1) de \(IslandPage.allCases.count): \(candidate.title)")
                .accessibilityAddTraits(candidate == page ? .isSelected : [])
            }
        }
    }
}
