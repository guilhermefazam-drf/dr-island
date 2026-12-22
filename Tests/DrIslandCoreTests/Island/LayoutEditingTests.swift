import Testing

@testable import DrIslandCore

@Suite struct LayoutEditingTests {
    @Test func tileHeights() {
        #expect(LayoutEditing.tileHeight(.regular) == 30)
        #expect(LayoutEditing.tileHeight(.compact) == 24)
    }

    @Test func columnHeightOfEmptyColumnIsOneTile() {
        #expect(LayoutEditing.columnHeight(count: 0, tileHeight: 30) == 30)
        #expect(LayoutEditing.columnHeight(count: 3, tileHeight: 30) == 102)
    }

    @Test func dropIndexBoundaries() {  // h 30, gap 6: midpoints 15, 51, 87
        #expect(LayoutEditing.dropIndex(y: -10, tileHeight: 30, count: 3) == 0)
        #expect(LayoutEditing.dropIndex(y: 14, tileHeight: 30, count: 3) == 0)
        #expect(LayoutEditing.dropIndex(y: 16, tileHeight: 30, count: 3) == 1)
        #expect(LayoutEditing.dropIndex(y: 51, tileHeight: 30, count: 3) == 1)
        #expect(LayoutEditing.dropIndex(y: 52, tileHeight: 30, count: 3) == 2)
        #expect(LayoutEditing.dropIndex(y: 1000, tileHeight: 30, count: 3) == 3)
    }

    @Test func dropIndexIntoEmptyColumn() {
        #expect(LayoutEditing.dropIndex(y: 200, tileHeight: 30, count: 0) == 0)
    }

    @Test func tileStatePrecedence() {
        #expect(LayoutEditing.tileState(enabled: false, shown: false, heldOutside: true) == .heldOutside)
        #expect(LayoutEditing.tileState(enabled: false, shown: false, heldOutside: false) == .disabled)
        #expect(LayoutEditing.tileState(enabled: true, shown: false, heldOutside: false) == .empty)
        #expect(LayoutEditing.tileState(enabled: true, shown: true, heldOutside: false) == .normal)
        // Hidden by the user wins over everything else.
        #expect(LayoutEditing.tileState(enabled: true, shown: true, heldOutside: false, hidden: true) == .hidden)
        #expect(LayoutEditing.tileState(enabled: false, shown: false, heldOutside: true, hidden: true) == .hidden)
    }

    @Test func hiddenCaptionAndHelp() {
        #expect(LayoutEditing.caption(.hidden, block: .music) == "oculto")
        #expect(LayoutEditing.visibilityHelp(hidden: false, block: .music) == "Ocultar «Música» da ilha")
        #expect(LayoutEditing.visibilityHelp(hidden: true, block: .music) == "Mostrar «Música» na ilha")
    }

    @Test func captions() {
        #expect(LayoutEditing.caption(.normal, block: .jira) == nil)
        #expect(LayoutEditing.caption(.empty, block: .jira) == "vazio")
        #expect(LayoutEditing.caption(.disabled, block: .focus) == "desligado")
        #expect(LayoutEditing.caption(.heldOutside, block: .music) == "no rodapé")
        #expect(LayoutEditing.caption(.heldOutside, block: .alerts) == "na faixa de eventos")
        #expect(LayoutEditing.caption(.heldOutside, block: .claude) == "na faixa de números")
    }

    @Test func landingSkipsOwnPlaceAndShiftsBelowIt() {
        // Own tile at 2 in a column of 5: slots 2 and 3 are around itself, so nothing changes.
        #expect(LayoutEditing.landing(index: 2, own: 2) == nil)
        #expect(LayoutEditing.landing(index: 3, own: 2) == nil)
        #expect(LayoutEditing.landing(index: 0, own: 2) == 0)
        #expect(LayoutEditing.landing(index: 5, own: 2) == 4)
        #expect(LayoutEditing.landing(index: 3, own: nil) == 3)  // another column
    }
}
