import SwiftUI

/// The last section of a page: what most people never need, closed until they ask for it. The options are rows of the
/// section itself (not a `DisclosureGroup`), so they keep the spacing and the dividers of every other section.
struct AdvancedSection<Content: View>: View {
    /// What is inside, so nobody has to open it to find out.
    let summary: String
    @ViewBuilder let content: Content
    /// Open in the pictures of `SettingsSnapshot`, so they show every option.
    @State private var expanded = SettingsSnapshot.folder != nil

    var body: some View {
        Section {
            Button {
                withAnimation { expanded.toggle() }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Avançado")
                        Text(summary).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(expanded ? "aberto" : "fechado")
            if expanded { content }
        }
    }
}
