import CoreGraphics

/// What a press on the closed island turned out to be (see `IslandPanel.sendEvent`).
enum IslandDragEvent {
    /// Still dragging: how far the pointer is from where the press started.
    case moved(CGVector)
    /// Let go after a drag: where the bar's centre would be, in screen coordinates.
    case ended(dropCentre: CGPoint)
    /// Let go without moving past the threshold.
    case click
}
