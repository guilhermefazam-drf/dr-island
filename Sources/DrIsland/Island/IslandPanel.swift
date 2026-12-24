import AppKit
import DrIslandCore
import SwiftUI

/// Transparent, click-through panel pinned to the top centre of the target screen.
/// It always has the expanded size so the SwiftUI spring animation needs no window resizing;
/// mouse events pass through to the apps below except while the island is expanded.
final class IslandPanel: NSPanel {
    init(frame: CGRect) {
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isFloatingPanel = true
        level = .statusBar  // after isFloatingPanel, which resets the level to .floating
        hidesOnDeactivate = false
        ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    }

    /// The frame the controller wants; AppKit/SwiftUI must never change it (the island animates inside it).
    var lockedFrame: CGRect?

    override func setFrame(_ frameRect: NSRect, display flag: Bool) {
        super.setFrame(lockedFrame ?? frameRect, display: flag)
    }

    /// The closed pill or bar, in screen coordinates, while it can be dragged (screens without a notch); nil = no drag.
    var dragZone: (() -> CGRect?)?
    var onDrag: ((IslandDragEvent) -> Void)?

    /// A press on the drag zone is tracked here: under `IslandPlacement.dragThreshold` it is a click, beyond it the
    /// panel follows the pointer until it is let go.
    override func sendEvent(_ event: NSEvent) {
        guard event.type == .leftMouseDown, let onDrag, let zone = dragZone?(), zone.contains(NSEvent.mouseLocation) else {
            super.sendEvent(event)
            return
        }
        let start = NSEvent.mouseLocation
        var dragging = false
        while let next = nextEvent(
            matching: [.leftMouseDragged, .leftMouseUp], until: .distantFuture, inMode: .eventTracking, dequeue: true)
        {
            let now = NSEvent.mouseLocation
            let delta = CGVector(dx: now.x - start.x, dy: now.y - start.y)
            let centre = CGPoint(x: zone.midX + delta.dx, y: zone.midY + delta.dy)
            if next.type == .leftMouseUp {
                onDrag(dragging ? .ended(centre: centre) : .click)
                return
            }
            if !dragging, IslandPlacement.isDrag(from: start, to: now) { dragging = true }
            if dragging { onDrag(.moved(delta, centre: centre)) }
        }
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    // The notch lives inside the menu bar area, which AppKit would otherwise push windows out of.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}
