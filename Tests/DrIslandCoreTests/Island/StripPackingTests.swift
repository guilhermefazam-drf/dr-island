import CoreGraphics
import Testing
@testable import DrIslandCore

@Suite struct StripPackingTests {
    private func pack(_ heights: [CGFloat], limit: CGFloat = 400) -> [[Int]] {
        StripPacking.columns(heights: heights, limit: limit, spacing: 10)
    }

    @Test func nothingToShareOut() { #expect(pack([]).isEmpty) }

    @Test func shortCardsShareAColumn() { #expect(pack([150, 110, 100]) == [[0, 1, 2]]) }

    @Test func aTallCardStartsANewColumn() { #expect(pack([150, 110, 330, 220]) == [[0, 1], [2], [3]]) }

    @Test func aCardOverTheLimitIsAloneInItsColumn() { #expect(pack([600, 100, 700]) == [[0], [1], [2]]) }

    @Test func columnsAreAsEvenAsTheyCanBe() {
        // Filling the first column to the brim would leave 390 and 90.
        #expect(pack([120, 120, 130, 90]) == [[0, 1], [2, 3]])
    }

    @Test func countsTheGapBetweenCards() {
        #expect(pack([195, 195]) == [[0, 1]])
        #expect(pack([196, 195]) == [[0], [1]])
    }
}
