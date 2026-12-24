import CoreGraphics

/// What a press on the closed island turned out to be (see `IslandPanel.sendEvent`).
enum IslandDragEvent {
    /// Still dragging: how far the pointer is from where the press started, and where the island's centre is now.
    case moved(CGVector, centre: CGPoint)
    /// Let go after a drag: where the island's centre is, in screen coordinates.
    case ended(centre: CGPoint)
    /// Let go without moving past the threshold.
    case click
}
