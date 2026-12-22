import Testing

@testable import DrIslandCore

@Suite struct ColumnHeightTests {
    @Test func columnsUseWhatTheScreenHasLeft() {
        #expect(ColumnHeight.maximum(screen: 1169, chrome: 200) == 929)
    }

    @Test func neverLessThanHalfTheScreen() {
        #expect(ColumnHeight.maximum(screen: 800, chrome: 500) == 400)
    }
}
