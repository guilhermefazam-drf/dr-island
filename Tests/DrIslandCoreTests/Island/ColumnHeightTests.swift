import Testing

@testable import DrIslandCore

@Suite struct ColumnHeightTests {
    @Test func theWholeIslandStaysWithinItsShareOfTheScreen() {
        #expect(ColumnHeight.maximum(screen: 1000, chrome: 200) == 500)
    }

    @Test func columnsKeepAMinimumOnAShortScreen() {
        #expect(ColumnHeight.maximum(screen: 600, chrome: 300) == ColumnHeight.minimum)
    }
}
