import Testing

@testable import DrIslandCore

@Suite struct CardSwitchTests {
    @Test func isOnOnlyWhenItsOptionIsOnAndItIsNotHidden() {
        #expect(CardSwitch(option: true, hidden: false).isOn)
        #expect(!CardSwitch(option: true, hidden: true).isOn)
        #expect(!CardSwitch(option: false, hidden: false).isOn)
        #expect(!CardSwitch(option: false, hidden: true).isOn)
    }

    @Test func aCardWithoutAnOptionFollowsTheLayout() {
        #expect(CardSwitch(option: nil, hidden: false).isOn)
        #expect(!CardSwitch(option: nil, hidden: true).isOn)
    }

    @Test func turningOnUndoesBothReasonsToBeOff() {
        for option in [true, false] {
            for hidden in [true, false] {
                let on = CardSwitch(option: option, hidden: hidden).turned(on: true)
                #expect(on == CardSwitch(option: true, hidden: false))
                #expect(on.isOn)
            }
        }
        #expect(CardSwitch(option: nil, hidden: true).turned(on: true) == CardSwitch(option: nil, hidden: false))
    }

    @Test func turningOffUsesTheOptionSoItsSourceStopsBeingRead() {
        #expect(CardSwitch(option: true, hidden: false).turned(on: false) == CardSwitch(option: false, hidden: false))
        #expect(CardSwitch(option: nil, hidden: false).turned(on: false) == CardSwitch(option: nil, hidden: true))
    }

    @Test func theEyeHidesWithoutTouchingTheOption() {
        #expect(CardSwitch(option: true, hidden: false).eyeToggled == CardSwitch(option: true, hidden: true))
        #expect(CardSwitch(option: false, hidden: false).eyeToggled == CardSwitch(option: true, hidden: false))
        #expect(CardSwitch(option: true, hidden: true).eyeToggled == CardSwitch(option: true, hidden: false))
    }

    /// Bento shows some cards in the numbers or the footer, where hiding them in the columns changes nothing.
    @Test func heldOutsideTheColumnsOnlyTheOptionCounts() {
        #expect(CardSwitch(option: true, hidden: true, heldOutside: true).isOn)
        #expect(!CardSwitch(option: false, hidden: false, heldOutside: true).isOn)
        #expect(CardSwitch(option: nil, hidden: true, heldOutside: true).isOn)
        #expect(!CardSwitch(option: nil, hidden: false, heldOutside: true).canSwitch)
        #expect(CardSwitch(option: true, hidden: false, heldOutside: true).canSwitch)
        #expect(CardSwitch(option: nil, hidden: false).canSwitch)
    }

    @Test func turningOffAHeldOutsideCardTurnsItsOptionOff() {
        let off = CardSwitch(option: true, hidden: true, heldOutside: true).turned(on: false)
        #expect(!off.isOn)
        #expect(off.option == false)
    }
}
