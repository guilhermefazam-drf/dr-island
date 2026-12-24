import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ThemeColorTests {
    private func close(_ a: ThemeColor, _ b: ThemeColor, within tolerance: Double = 0.0001) -> Bool {
        abs(a.r - b.r) < tolerance && abs(a.g - b.g) < tolerance && abs(a.b - b.b) < tolerance && abs(a.a - b.a) < tolerance
    }

    @Test func hexSplitsIntoChannels() {
        let c = ThemeColor(0xFF8000, alpha: 0.5)
        #expect(c.r == 1 && c.b == 0 && c.a == 0.5)
        #expect(abs(c.g - 128.0 / 255) < 0.0001)
    }

    @Test func overPaintsSourceOverAnOpaqueBase() {
        let half = ThemeColor(0xFFFFFF, alpha: 0.5)
        #expect(close(half.over(ThemeColor(0x000000)), ThemeColor(r: 0.5, g: 0.5, b: 0.5)))
        #expect(ThemeColor(0x00A6E5).over(ThemeColor(0xFF0000)) == ThemeColor(0x00A6E5))
    }

    @Test func overTwoClearColoursIsClear() {
        let clear = ThemeColor(r: 1, g: 1, b: 1, a: 0)
        #expect(clear.over(clear) == ThemeColor(r: 0, g: 0, b: 0, a: 0))
    }

    @Test func mixedMovesEveryChannelAndClampsTheAmount() {
        let black = ThemeColor(0x000000, alpha: 0)
        let white = ThemeColor(0xFFFFFF)
        #expect(close(black.mixed(with: white, amount: 0.25), ThemeColor(r: 0.25, g: 0.25, b: 0.25, a: 0.25)))
        #expect(black.mixed(with: white, amount: -1) == black)
        #expect(black.mixed(with: white, amount: 3) == white)
    }

    @Test func withAlphaKeepsTheColourAndClamps() {
        let c = ThemeColor(0x336699)
        #expect(c.withAlpha(0.3) == ThemeColor(0x336699, alpha: 0.3))
        #expect(c.withAlpha(2).a == 1)
        #expect(c.withAlpha(-1).a == 0)
    }

    @Test func luminanceFollowsWCAG() {
        #expect(ThemeColor(0x000000).luminance == 0)
        #expect(abs(ThemeColor(0xFFFFFF).luminance - 1) < 0.0001)
        #expect(ThemeColor(0x00FF00).luminance > ThemeColor(0xFF0000).luminance)
    }

    @Test func aTranslucentColourIsPaintedBeforeTheContrast() {
        let base = ThemeColor(0x000000)
        let faint = ThemeColor(0xFFFFFF, alpha: 0.1)
        #expect(faint.contrast(with: base) == faint.over(base).contrast(with: base))
        #expect(faint.contrast(with: base) < ThemeColor(0xFFFFFF).contrast(with: base))
    }
}
