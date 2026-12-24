import AppKit
import DrIslandCore
import SwiftUI

/// The faint outline of where the dragged island will settle, like the one macOS shows while tiling a window. It has a
/// panel of its own, under the island's, that exists only during a drag.
@MainActor
final class IslandDropHint {
    @MainActor @Observable
    final class Model {
        var rect = CGRect.zero
        var edge: IslandPlacement.Edge?
        var visible = false
    }

    private let model = Model()
    private var panel: NSPanel?
    private var screenFrame = CGRect.zero

    /// Shows the outline at `rect` (screen coordinates), gliding there from the last place.
    func show(_ rect: CGRect, edge: IslandPlacement.Edge?, on screen: NSScreen, reduceMotion: Bool) {
        if panel == nil { open(on: screen) }
        let local = CGRect(x: rect.minX - screenFrame.minX, y: screenFrame.maxY - rect.maxY, width: rect.width, height: rect.height)
        guard model.rect != local || !model.visible else { return }
        if model.visible, !reduceMotion {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                model.rect = local
                model.edge = edge
            }
        } else {
            model.rect = local
            model.edge = edge
            withAnimation(.easeOut(duration: 0.18)) { model.visible = true }
        }
    }

    func hide() {
        guard let panel else { return }
        self.panel = nil
        withAnimation(.easeOut(duration: 0.2)) {
            model.visible = false
        } completion: {
            panel.orderOut(nil)
        }
    }

    private func open(on screen: NSScreen) {
        screenFrame = screen.frame
        let panel = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.isFloatingPanel = true
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue - 1)
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let host = NSHostingView(rootView: IslandDropHintView(model: model))
        host.sizingOptions = []
        panel.contentView = host
        panel.setFrame(screen.frame, display: true)
        panel.orderFrontRegardless()
        self.panel = panel
    }
}

private struct IslandDropHintView: View {
    let model: IslandDropHint.Model

    var body: some View {
        let shape = UnevenRoundedRectangle.island(at: model.edge, floating: false)
        shape.fill(Color.white.opacity(0.16))
            .overlay { shape.stroke(Color.white.opacity(0.55), lineWidth: 1.5) }
            // Seen on a white window too.
            .shadow(color: .black.opacity(0.35), radius: 6)
            .frame(width: model.rect.width, height: model.rect.height)
            .position(x: model.rect.midX, y: model.rect.midY)
            .opacity(model.visible ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
