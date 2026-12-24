import AppKit
import DrIslandCore
import SwiftUI

struct IslandTipModifier: ViewModifier {
    /// The view's frame, kept out of SwiftUI state: it changes on every frame while the island animates, and only the
    /// hover reads it, so storing it must not redraw anything.
    private final class Anchor { var frame: CGRect = .zero }

    let text: String
    let reads: IslandTipReading
    @Environment(IslandTipCenter.self) private var tips: IslandTipCenter?
    @State private var anchor = Anchor()
    @State private var pending: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .named(islandRootSpace))
            } action: {
                anchor.frame = $0
            }
            .onHover { inside in
                pending?.cancel()
                guard !text.isEmpty else { return }
                guard inside else { tips?.tip = nil; return }
                pending = Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(350))
                    guard !Task.isCancelled else { return }
                    tips?.tip = IslandTipData(text: text, anchor: anchor.frame)
                }
            }
            .onDisappear {
                pending?.cancel(); tips?.tip = nil
            }
            .modifier(Reading(text: text, reads: reads))
    }

    private struct Reading: ViewModifier {
        let text: String
        let reads: IslandTipReading

        func body(content: Content) -> some View {
            // An empty label or hint would silence the view.
            switch text.isEmpty ? .nothing : reads {
            case .label: content.accessibilityLabel(text)
            case .hint: content.accessibilityHint(text)
            case .nothing: content
            }
        }
    }
}

extension View {
    /// Hover label that works in the island (see `IslandTipData`). For VoiceOver it is the view's name unless `reads` says
    /// otherwise: a view with text of its own must pass `.hint`, or the tip replaces that text.
    func islandTip(_ text: String, reads: IslandTipReading = .label) -> some View {
        modifier(IslandTipModifier(text: text, reads: reads))
    }
}
