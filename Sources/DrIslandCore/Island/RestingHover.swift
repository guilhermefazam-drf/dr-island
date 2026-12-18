import Foundation

/// Without a notch the island opens only once the pointer has rested on it for `delay`: every movement restarts the
/// wait, so aiming along the bar before a drag never opens it.
public struct RestingHover: Sendable {
    public let delay: TimeInterval
    private var lastMove: Date?

    public init(delay: TimeInterval) { self.delay = delay }

    public mutating func moved(at date: Date) { lastMove = date }
    public mutating func reset() { lastMove = nil }

    public func isResting(at date: Date) -> Bool {
        guard let lastMove else { return false }
        return date.timeIntervalSince(lastMove) >= delay
    }
}
