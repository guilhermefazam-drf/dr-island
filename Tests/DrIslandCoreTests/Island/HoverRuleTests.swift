import Testing

@testable import DrIslandCore

@Suite struct HoverRuleTests {
    private func closes(hover: Bool = false, expanded: Bool = true, previewing: Bool = false, pinned: Bool = false) -> Bool {
        HoverRule.closesWhenHoverIsOff(expandOnHover: hover, expanded: expanded, previewing: previewing, pinned: pinned)
    }

    @Test func turningHoverOffClosesAnIslandThePointerOpened() {
        #expect(closes())
        #expect(!closes(hover: true))
        #expect(!closes(expanded: false))
        #expect(!closes(previewing: true))
    }

    @Test func anIslandOpenedByTheShortcutStaysOpen() {
        #expect(!closes(pinned: true))
    }
}
