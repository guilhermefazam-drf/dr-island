import CoreGraphics
import Foundation

/// Where the user dragged the island: one of the four edges, and how far along it. No placement (nil) means the
/// default: the island around the notch, or the pill at the top centre on a screen without one. Screen rects are in AppKit
/// coordinates (y grows upwards).
public struct IslandPlacement: Codable, Equatable, Sendable {
    public enum Edge: String, Codable, Sendable { case top, bottom, left, right }

    public var edge: Edge
    /// Centre of the bar, 0…1 across the screen width (top, bottom) or up the visible frame (sides: 0 = bottom),
    /// so it survives a change of resolution. Named `x` for both to keep the saved format.
    public var x: Double

    public var isSide: Bool { edge == .left || edge == .right }

    public init(edge: Edge, x: Double) { self.edge = edge; self.x = x }

    /// The bar shown off-centre; the same width as the mini island, so alerts sit right on it.
    public static let barWidth: CGFloat = 320
    /// Movement under this is a click, not a drag.
    public static let dragThreshold: CGFloat = 4
    /// Room kept between the open strip and the screen's sides.
    public static let stripMargin: CGFloat = 12
    /// At the bottom the bar floats this far above the Dock (its border needs the room inside the panel).
    public static let bottomGap: CGFloat = 6
    /// The closed bar on a side: a narrow column with the numbers stacked.
    public static let sideBarSize = CGSize(width: 44, height: 220)
    /// Room kept between the side bar (and its open card) and the visible frame's top and bottom.
    public static let sideMargin: CGFloat = 12
    /// How close to the top centre still counts as "back in the centre".
    public static let centreTolerance = 0.02

    public var isCentred: Bool { edge == .top && abs(x - 0.5) <= Self.centreTolerance }

    /// «Em cima, à direita», «À esquerda, ao meio» and so on, by thirds.
    public var label: String {
        if isSide {
            let height = x > 2.0 / 3 ? "em cima" : x < 1.0 / 3 ? "em baixo" : "ao meio"
            return (edge == .left ? "À esquerda, " : "À direita, ") + height
        }
        let side = x < 1.0 / 3 ? "à esquerda" : x > 2.0 / 3 ? "à direita" : "ao centro"
        return (edge == .top ? "Em cima, " : "Em baixo, ") + side
    }

    public static func snap(dropCentre: CGPoint, screen: CGRect) -> IslandPlacement? {
        snap(dropCentre: dropCentre, screen: screen, visible: screen)
    }

    /// As `snap(dropCentre:screen:visible:)`, and a bar at the top that would be partly hidden behind the camera
    /// cut-out (`notch`, nil on a screen without one) goes back into the notch instead.
    public static func snap(dropCentre: CGPoint, screen: CGRect, visible: CGRect, notch: CGRect?) -> IslandPlacement? {
        guard let placement = snap(dropCentre: dropCentre, screen: screen, visible: visible) else { return nil }
        if let notch, placement.edge == .top,
            placement.barRect(screen: screen, visible: visible, barHeight: notch.height).intersects(notch)
        {
            return nil
        }
        return placement
    }

    /// Where a bar dropped at `dropCentre` settles: the nearest of the four edges, kept whole inside `screen` (even
    /// when the pointer was let go over another display). A tie (a corner) goes to the top or the bottom. Nil when
    /// that is the top centre, the default place.
    public static func snap(dropCentre: CGPoint, screen: CGRect, visible: CGRect) -> IslandPlacement? {
        let point = CGPoint(x: min(max(dropCentre.x, screen.minX), screen.maxX), y: min(max(dropCentre.y, screen.minY), screen.maxY))
        let toTop = screen.maxY - point.y, toBottom = point.y - screen.minY
        let toLeft = point.x - screen.minX, toRight = screen.maxX - point.x
        let vertical = min(toTop, toBottom)
        if min(toLeft, toRight) < vertical {
            let span = visible.height
            let fraction = span > 0 ? Double((point.y - visible.minY) / span) : 0.5
            return IslandPlacement(edge: toLeft <= toRight ? .left : .right, x: min(max(fraction, 0), 1))
        }
        let edge: Edge = toTop <= toBottom ? .top : .bottom
        let centre = clampedCentre(point.x, in: screen)
        let placement = IslandPlacement(edge: edge, x: screen.width > 0 ? Double((centre - screen.minX) / screen.width) : 0.5)
        return placement.isCentred ? nil : placement
    }

    /// The bar's centre on `screen`, kept whole inside it.
    public func barCentreX(in screen: CGRect) -> CGFloat {
        Self.clampedCentre(screen.minX + CGFloat(x) * screen.width, in: screen)
    }

    /// The panel spans the whole screen width; at the top it is flush with the screen's top edge (over the menu bar,
    /// like the pill), at the bottom it sits on the visible frame, above the Dock.
    /// On a side it is `sideWidth` wide against that edge and as tall as the visible frame.
    public func panelFrame(screen: CGRect, visible: CGRect, height: CGFloat, sideWidth: CGFloat = 0) -> CGRect {
        switch edge {
        // Against the visible frame's side, so a Dock on that side stays clear.
        case .left: return CGRect(x: visible.minX, y: visible.minY, width: sideWidth, height: visible.height)
        case .right: return CGRect(x: visible.maxX - sideWidth, y: visible.minY, width: sideWidth, height: visible.height)
        case .top, .bottom:
            let y = edge == .top ? screen.maxY - height : visible.minY
            return CGRect(x: screen.minX, y: y, width: screen.width, height: height)
        }
    }

    /// The side panel: the bar, one column of cards beside it, and a margin on each side of the card.
    public static func sidePanelWidth(columnWidth: CGFloat) -> CGFloat {
        columnWidth + sideBarSize.width + 3 * sideMargin
    }

    /// The side bar's centre, kept inside the visible frame with `sideMargin` to spare.
    public func sideBarCentreY(in visible: CGRect) -> CGFloat {
        let half = Self.sideBarSize.height / 2 + Self.sideMargin
        let low = visible.minY + half, high = visible.maxY - half
        guard low <= high else { return visible.midY }
        return min(max(visible.minY + CGFloat(x) * visible.height, low), high)
    }

    /// The open side card's centre: level with the bar when it fits, moved to stay inside the visible frame, and the
    /// frame's middle when it is taller than that.
    public static func sideCardY(cardHeight: CGFloat, barCentreY: CGFloat, visible: CGRect) -> CGFloat {
        let low = visible.minY + sideMargin + cardHeight / 2, high = visible.maxY - sideMargin - cardHeight / 2
        guard low <= high else { return visible.midY }
        return min(max(barCentreY, low), high)
    }

    /// The open side island, for hover and clicks: the bar and the card beside it (level with the bar, kept inside
    /// the visible frame), not the panel's whole column.
    public func sideOpenRect(screen: CGRect, visible: CGRect, cardSize: CGSize) -> CGRect {
        let bar = barRect(screen: screen, visible: visible, barHeight: 0)
        let centreY = Self.sideCardY(cardHeight: cardSize.height, barCentreY: bar.midY, visible: visible)
        let gap = Self.sideMargin
        let x = edge == .left ? bar.maxX + gap : bar.minX - gap - cardSize.width
        let card = CGRect(x: x, y: centreY - cardSize.height / 2, width: cardSize.width, height: cardSize.height)
        return card.union(bar)
    }

    /// Whether the island's panel must be rebuilt. The visible frame (it moves with the Dock) only matters off-centre,
    /// where it places the bar: rebuilding the centred island for it would cut its animations short.
    public static func needsRebuild(
        screen: CGRect, visible: CGRect, placement: IslandPlacement?,
        newScreen: CGRect, newVisible: CGRect, newPlacement: IslandPlacement?
    ) -> Bool {
        if screen != newScreen || placement != newPlacement { return true }
        return newPlacement != nil && visible != newVisible
    }

    /// The closed bar, for hover and drag hit-testing.
    public func barRect(screen: CGRect, visible: CGRect, barHeight: CGFloat) -> CGRect {
        if isSide {
            let size = Self.sideBarSize
            let x = edge == .left ? visible.minX : visible.maxX - size.width
            return CGRect(x: x, y: sideBarCentreY(in: visible) - size.height / 2, width: size.width, height: size.height)
        }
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

    /// The placement in use: the saved one, unless a debug override forces one for the whole run.
    public static func effective(stored: IslandPlacement?, override: IslandPlacement?) -> IslandPlacement? {
        override ?? stored
    }

    /// The island around the notch opens as soon as the pointer reaches it, so it only comes out with ⌘ held;
    /// anywhere else it is dragged directly.
    public static func canDrag(inNotch: Bool, commandHeld: Bool) -> Bool {
        !inNotch || commandHeld
    }

    public enum HoverOpen: Equatable, Sendable { case now, afterRest, never }

    /// When hovering opens the island: at once around the notch (as always), not at all there while ⌘ is held (a
    /// drag is about to start), and elsewhere once the pointer rests on it, so a drag does not open it halfway.
    public static func hoverOpen(inNotch: Bool, commandHeld: Bool) -> HoverOpen {
        guard inNotch else { return .afterRest }
        return commandHeld ? .never : .now
    }

    public static func isDrag(from start: CGPoint, to end: CGPoint) -> Bool {
        hypot(end.x - start.x, end.y - start.y) >= dragThreshold
    }

    /// "top:0.85", "bottom:0.2" or "left:0.5", from `DR_ISLAND_PLACEMENT`.
    public static func parse(_ text: String) -> IslandPlacement? {
        let parts = text.split(separator: ":")
        guard parts.count == 2, let edge = Edge(rawValue: String(parts[0])), let x = Double(parts[1]), (0...1).contains(x) else {
            return nil
        }
        return IslandPlacement(edge: edge, x: x)
    }

    private static func clampedCentre(_ centre: CGFloat, in screen: CGRect) -> CGFloat {
        let low = screen.minX + barWidth / 2, high = screen.maxX - barWidth / 2
        guard low <= high else { return screen.midX }
        return min(max(centre, low), high)
    }
}
