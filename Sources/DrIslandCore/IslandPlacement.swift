import CoreGraphics
import Foundation

/// Where the user dragged the island on a screen without a notch: the top or the bottom edge, and how far across.
/// No placement (nil) means the default: the pill at the top centre, as on a notch. Screen rects are in AppKit
/// coordinates (y grows upwards).
public struct IslandPlacement: Codable, Equatable, Sendable {
    public enum Edge: String, Codable, Sendable { case top, bottom }

    public var edge: Edge
    /// Centre of the bar, 0…1 across the screen width, so it survives a change of resolution.
    public var x: Double

    public init(edge: Edge, x: Double) { self.edge = edge; self.x = x }

    /// The bar shown off-centre; the same width as the mini island, so alerts sit right on it.
    public static let barWidth: CGFloat = 320
    /// Movement under this is a click, not a drag.
    public static let dragThreshold: CGFloat = 4
    /// Room kept between the open strip and the screen's sides.
    public static let stripMargin: CGFloat = 12
    /// At the bottom the bar floats this far above the Dock (its border needs the room inside the panel).
    public static let bottomGap: CGFloat = 6
    /// How close to the top centre still counts as "back in the centre".
    public static let centreTolerance = 0.02

    public var isCentred: Bool { edge == .top && abs(x - 0.5) <= Self.centreTolerance }

    /// «Em cima, à direita» and so on, by thirds of the screen.
    public var label: String {
        let side = x < 1.0 / 3 ? "à esquerda" : x > 2.0 / 3 ? "à direita" : "ao centro"
        return (edge == .top ? "Em cima, " : "Em baixo, ") + side
    }

    /// Where a bar dropped at `dropCentre` settles: the nearer edge, kept whole inside `screen` (even when the pointer
    /// was let go over another display). Nil when that is the top centre, the default place.
    public static func snap(dropCentre: CGPoint, screen: CGRect) -> IslandPlacement? {
        let edge: Edge = dropCentre.y >= screen.midY ? .top : .bottom
        let centre = clampedCentre(dropCentre.x, in: screen)
        let placement = IslandPlacement(edge: edge, x: screen.width > 0 ? Double((centre - screen.minX) / screen.width) : 0.5)
        return placement.isCentred ? nil : placement
    }

    /// The bar's centre on `screen`, kept whole inside it.
    public func barCentreX(in screen: CGRect) -> CGFloat {
        Self.clampedCentre(screen.minX + CGFloat(x) * screen.width, in: screen)
    }

    /// The panel spans the whole screen width; at the top it is flush with the screen's top edge (over the menu bar,
    /// like the pill), at the bottom it sits on the visible frame, above the Dock.
    public func panelFrame(screen: CGRect, visible: CGRect, height: CGFloat) -> CGRect {
        let y = edge == .top ? screen.maxY - height : visible.minY
        return CGRect(x: screen.minX, y: y, width: screen.width, height: height)
    }

    /// The closed bar, for hover and drag hit-testing.
    public func barRect(screen: CGRect, visible: CGRect, barHeight: CGFloat) -> CGRect {
        let y = edge == .top ? screen.maxY - barHeight : visible.minY + Self.bottomGap
        return CGRect(x: barCentreX(in: screen) - Self.barWidth / 2, y: y, width: Self.barWidth, height: barHeight)
    }

    /// The open strip's centre: under the bar when it fits, shifted inwards to keep `stripMargin` from the sides,
    /// and the screen's centre when it is wider than the screen.
    public static func stripCentreX(stripWidth: CGFloat, barCentreX: CGFloat, screen: CGRect) -> CGFloat {
        let low = screen.minX + stripMargin + stripWidth / 2, high = screen.maxX - stripMargin - stripWidth / 2
        guard low <= high else { return screen.midX }
        return min(max(barCentreX, low), high)
    }

    /// The placement in use: none on a notch (a saved one is kept for when the screen has no notch again), unless a
    /// debug override forces it for the whole run.
    public static func effective(stored: IslandPlacement?, hasNotch: Bool, override: IslandPlacement?) -> IslandPlacement? {
        if let override { return override }
        return hasNotch ? nil : stored
    }

    public static func isDrag(from start: CGPoint, to end: CGPoint) -> Bool {
        hypot(end.x - start.x, end.y - start.y) >= dragThreshold
    }

    /// "top:0.85" or "bottom:0.2", from `DR_ISLAND_PLACEMENT`.
    public static func parse(_ text: String) -> IslandPlacement? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, let edge = Edge(rawValue: String(parts[0])), let x = Double(parts[1]), (0...1).contains(x) else { return nil }
        return IslandPlacement(edge: edge, x: x)
    }

    private static func clampedCentre(_ centre: CGFloat, in screen: CGRect) -> CGFloat {
        let low = screen.minX + barWidth / 2, high = screen.maxX - barWidth / 2
        guard low <= high else { return screen.midX }
        return min(max(centre, low), high)
    }
}
