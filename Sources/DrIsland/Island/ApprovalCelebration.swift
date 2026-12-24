import DrIslandCore
import SwiftUI

/// Someone approved one of the user's PRs, drawn over the mini island: a green comet laps its outline, the border lights
/// up as it closes, and a round avatar with the approver's initials (one per approver, up to three) slides out from
/// behind its right edge with a small tick, holds and fades. Smaller than `ConfettiBurst`, which stays for the whole
/// approval bar and for merges. Plays whenever `tick` changes; lay it out at the mini island's own size.
struct ApprovalCelebration: View {
    let tick: Int
    /// Who approved (names or logins), shown as initials.
    let approvers: [String]
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let thickness: CGFloat
    /// How far below the top of the rows the approval's own row starts, so the avatars sit beside it.
    var rowOffset: CGFloat = 0
    /// The avatars come out on the left instead (the island on the screen's right side, with the bar to its right).
    var avatarsLeading = false
    @Environment(\.islandPalette) private var palette
    /// Drawn mirrored at the bottom of the screen: the outline closes, gravity flips and the avatars stay upright.
    @Environment(\.islandAnchor) private var anchor
    @State private var startedAt: Date?

    private static let duration: TimeInterval = 2.8
    private static let avatar: CGFloat = 24

    var body: some View {
        // Clock-driven like the confetti: the lap, the flash and the avatars each run on their own stretch of `t`.
        TimelineView(.animation(paused: startedAt == nil)) { context in
            let t = startedAt.map { context.date.timeIntervalSince($0) / Self.duration } ?? 1
            ZStack(alignment: .top) {
                if t >= 0 && t < 1 {
                    comet(t)
                    sparks(t)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .overlay(alignment: avatarsLeading ? .topLeading : .topTrailing) {
                if t >= 0 && t < 1 { avatars(t) }
            }
        }
        .onChange(of: tick) { _, _ in
            let now = Date()
            startedAt = now
            Task {
                try? await Task.sleep(for: .seconds(Self.duration + 0.1))
                if startedAt == now { startedAt = nil }
            }
        }
    }

    private var initials: [String] {
        Array(approvers.compactMap { Owner.initials($0) }.prefix(3))
    }

    // MARK: Comet

    @ViewBuilder private func comet(_ t: Double) -> some View {
        let green = Color(palette.green)
        let outline = IslandShape(
            widthProgress: 1, heightProgress: 1, notchWidth: notchWidth, notchHeight: notchHeight,
            collapsedRadius: 10, expandedRadius: 18, outlineOnly: true, closedTop: anchor != .top)
        // The head goes round in the first ~1 s, the tail leaves a little later (lap runs to 1.3).
        let lap = Self.lap(t)
        let segments: [(from: CGFloat, to: CGFloat, opacity: Double, width: CGFloat)] = [
            (0.30, 0.20, 0.20, 0), (0.20, 0.10, 0.45, 0.5), (0.10, 0.03, 0.80, 1), (0.03, 0, 1, 2),
        ]
        ForEach(segments.indices, id: \.self) { i in
            let s = segments[i]
            outline.trim(from: min(max(lap - s.from, 0), 1), to: min(max(lap - s.to, 0), 1))
                .stroke(i == segments.count - 1 ? Color.white : green, style: StrokeStyle(lineWidth: thickness + s.width, lineCap: .round))
                .shadow(color: green.opacity(0.9 * s.opacity), radius: 3 + 4 * s.opacity)
                .opacity(s.opacity)
        }
        // The border lights up as the head comes back round, then fades.
        let flash = t < 0.3 ? 0 : t < 0.36 ? (t - 0.3) / 0.06 : max(0, 1 - (t - 0.36) / 0.25)
        outline.stroke(green, style: StrokeStyle(lineWidth: thickness + 1.5, lineCap: .round))
            .shadow(color: green.opacity(0.9), radius: 7)
            .opacity(flash)
    }

    /// Where the comet's head is along the outline (past 1 only the tail is still going round).
    private static func lap(_ t: Double) -> CGFloat { 1.3 * CGFloat(easeInOut(min(1, t / 0.38))) }

    // MARK: Sparks

    private struct Spark {
        let birth: Double  // in `t`
        let angle: Double  // spread around the outward direction, radians
        let speed: CGFloat  // pt per second
        let life: Double  // seconds
        let colorIndex: Int
        let width: CGFloat
    }

    /// Fixed, like the confetti pieces: a pseudo-random but repeatable spray. The first ones fly off the head while it
    /// laps the outline; the last ones burst from where the lap closes.
    private static let sparks: [Spark] = {
        func noise(_ i: Int, _ salt: Int) -> Double {
            let x = sin(Double(i * 127 + salt * 311) * 12.9898) * 43758.5453
            return x - x.rounded(.down)
        }
        let trail = (0..<120).map { i in
            Spark(
                birth: 0.02 + 0.235 * Double(i) / 120, angle: (noise(i, 1) - 0.5) * 2.2, speed: 40 + 90 * CGFloat(noise(i, 2)),
                life: 0.14 + 0.24 * noise(i, 3), colorIndex: Int(noise(i, 4) * 10), width: 1 + CGFloat(noise(i, 5)))
        }
        let burst = (0..<18).map { i in
            Spark(
                birth: 0.255 + 0.01 * noise(i, 6), angle: (noise(i, 7) - 0.5) * 3.4, speed: 60 + 80 * CGFloat(noise(i, 8)),
                life: 0.3 + 0.25 * noise(i, 9), colorIndex: Int(noise(i, 10) * 10), width: 1.2 + CGFloat(noise(i, 11)))
        }
        return trail + burst
    }()

    /// Sparks thrown off the comet's head: each leaves outwards from where the head was when it was born, slows, drops
    /// a little and burns out as a short streak.
    private func sparks(_ t: Double) -> some View {
        let margin: CGFloat = 40  // room for sparks that fly past the island's edge
        let green = palette.green, amber = palette.amber
        let gravity: CGFloat = anchor == .bottom ? -70 : 70
        return Canvas { context, size in
            let rect = CGRect(x: margin, y: 0, width: size.width - 2 * margin, height: size.height - margin)
            let path = IslandShape(
                widthProgress: 1, heightProgress: 1, notchWidth: notchWidth, notchHeight: notchHeight,
                collapsedRadius: 10, expandedRadius: 18, outlineOnly: true, closedTop: anchor != .top
            ).path(in: rect)
            let centre = CGPoint(x: rect.midX, y: rect.minY + notchHeight / 2)
            func point(at f: CGFloat) -> CGPoint? {
                let f = min(max(f, 0.001), 1)
                return path.trimmedPath(from: 0, to: f).currentPoint
            }
            let now = t * Self.duration
            for spark in Self.sparks {
                let age = now - spark.birth * Self.duration
                guard age > 0, age < spark.life, let origin = point(at: Self.lap(spark.birth)) else { continue }
                var out = CGVector(dx: origin.x - centre.x, dy: origin.y - centre.y)
                let len = max(1, hypot(out.dx, out.dy)); out = CGVector(dx: out.dx / len, dy: out.dy / len)
                let base = atan2(out.dy, out.dx) + spark.angle
                let k = CGFloat(age)
                let fade0 = 1 - age / spark.life  // the streak shortens as it burns out
                // Drag: travel eases off; gravity pulls down.
                let travel = spark.speed * k * (1 - 0.6 * k / CGFloat(spark.life))
                let head = CGPoint(x: origin.x + cos(base) * travel, y: origin.y + sin(base) * travel + gravity * k * k)
                let tailTravel = max(0, travel - 4 - 6 * CGFloat(fade0))
                let tail = CGPoint(x: origin.x + cos(base) * tailTravel, y: origin.y + sin(base) * tailTravel + gravity * k * k * 0.8)
                let fade = 1 - age / spark.life
                let color: Color = spark.colorIndex < 4 ? .white : spark.colorIndex < 8 ? Color(green) : Color(amber)
                var line = Path(); line.move(to: tail); line.addLine(to: head)
                context.stroke(line, with: .color(color.opacity(fade)), style: StrokeStyle(lineWidth: spark.width, lineCap: .round))
            }
        }
        .padding(.horizontal, -margin)
        .padding(.bottom, -margin)
        .shadow(color: Color(green).opacity(0.8), radius: 3)
        .allowsHitTesting(false)
    }

    // MARK: Avatars

    private func avatars(_ t: Double) -> some View {
        let gap: CGFloat = 10
        let overlap: CGFloat = 8
        return HStack(spacing: -overlap) {
            ForEach(Array(initials.enumerated()), id: \.offset) { index, text in
                // Each one comes out a beat after the one before, once the lap has closed.
                let local = max(0, min(1, (t - 0.34 - Double(index) * 0.05) / 0.16))
                let out = Self.backOut(local)
                avatar(text)
                    .islandUpright()
                    .offset(x: (avatarsLeading ? 1 : -1) * (Self.avatar + gap) * (1 - out))  // starts tucked behind the island's edge
                    .scaleEffect(0.6 + 0.4 * CGFloat(min(1, local * 1.5)))
                    .opacity(min(1, local * 2) * min(1, (1 - t) * 6))
                    .zIndex(Double(-index))
            }
        }
        .padding(.top, notchHeight + 6 + rowOffset + (IslandLayout.peekRowHeight - Self.avatar) / 2)
        .offset(x: (avatarsLeading ? -1 : 1) * (CGFloat(initials.count) * (Self.avatar - overlap) + overlap + gap))
    }

    private func avatar(_ text: String) -> some View {
        let green = Color(palette.green)
        return Text(text)
            .font(.system(size: 9.5, weight: .bold, design: .rounded))
            .foregroundStyle(Color.white)
            .frame(width: Self.avatar, height: Self.avatar)
            .background(Circle().fill(Color.black))
            .overlay(Circle().stroke(green, lineWidth: 1.5))
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "checkmark")
                    .font(.system(size: 6, weight: .heavy))
                    .foregroundStyle(Color.black)
                    .frame(width: 11, height: 11)
                    .background(Circle().fill(green))
                    .overlay(Circle().stroke(Color.black, lineWidth: 1))
                    .offset(x: 3, y: 3)
            }
            .shadow(color: green.opacity(0.6), radius: 5)
    }

    // MARK: Curves

    private static func easeInOut(_ x: Double) -> Double { x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2 }

    /// Overshoots a little past 1 and settles, so each avatar pops out.
    private static func backOut(_ x: Double) -> CGFloat {
        let c1 = 1.70158, c3 = c1 + 1
        return CGFloat(1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2))
    }
}
