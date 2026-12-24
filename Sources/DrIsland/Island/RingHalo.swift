import AppKit
import SwiftUI

/// The soft light around the closed island's border (or a stretch of it). It goes behind the island, so it only shines
/// outwards. Drawn with wider and wider faint strokes: a blur does not work as the mask of a Core Animation layer.
struct RingHalo: NSViewRepresentable {
    /// How far the light reaches; the view needs this much room around the border.
    static let reach: CGFloat = 16

    let colors: [Color]
    let shape: NotchRing
    let thickness: CGFloat
    /// The stretch of the border it lights, 0…1 from its left end.
    var from: CGFloat = 0
    var to: CGFloat = 1
    let moves: Bool

    func makeNSView(context: Context) -> RingHaloView { RingHaloView() }

    func updateNSView(_ view: RingHaloView, context: Context) {
        view.update(colors: colors.map { NSColor($0).cgColor }, moves: moves, breathes: true)
        view.update(shape: shape, thickness: thickness, from: from, to: to)
    }
}

final class RingHaloView: FlowingGradientView {
    private static let strokes = 20
    /// How far each side of a boundary between two halos their colours cross over.
    private static let crossing: CGFloat = 14

    private let light = CALayer()
    private let rings = (0..<RingHaloView.strokes).map { _ in CAShapeLayer() }
    private var shape = NotchRing(cornerRadius: 0, inset: 0)
    private var thickness: CGFloat = 0
    private var from: CGFloat = 0, to: CGFloat = 1

    override var isFlipped: Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        for (index, ring) in rings.enumerated() {
            ring.fillColor = nil
            // Fainter outwards, so the light falls off without visible steps.
            let place = CGFloat(index) / CGFloat(rings.count)
            ring.strokeColor = NSColor.black.withAlphaComponent(0.008 + 0.11 * pow(1 - place, 1.4)).cgColor
            light.addSublayer(ring)
        }
        layer?.mask = light
    }

    func update(shape: NotchRing, thickness: CGFloat, from: CGFloat, to: CGFloat) {
        self.shape = shape
        self.thickness = thickness
        self.from = from
        self.to = to
        needsLayout = true
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        light.frame = bounds
        // Only the colours move, so the strokes are drawn once and kept until the size changes.
        light.shouldRasterize = true
        light.rasterizationScale = window?.backingScaleFactor ?? 2
        let border = bounds.insetBy(dx: RingHalo.reach, dy: RingHalo.reach)
        let path = shape.path(in: border).cgPath
        let crossing = Self.crossing / max(border.width + 2 * border.height, 1)
        for (index, ring) in rings.enumerated() {
            ring.frame = bounds
            ring.path = path
            ring.lineWidth = thickness + 2 * RingHalo.reach * CGFloat(index + 1) / CGFloat(rings.count)
            // Where two halos meet, each stroke changes over at its own place (the same in both), mixing the colours.
            let shift = crossing * (2 * CGFloat(index * 7 % rings.count) / CGFloat(rings.count - 1) - 1)
            ring.strokeStart = from > 0 && from < 1 ? min(max(from + shift, 0), 1) : from
            ring.strokeEnd = to > 0 && to < 1 ? min(max(to + shift, 0), 1) : to
        }
        CATransaction.commit()
    }
}
