import Testing

@testable import DrIslandCore

@Suite struct OwnerTests {
    @Test func firstAndLastNameGiveTheInitials() {
        #expect(Owner.initials("Luís Pedro Costa") == "LC")
        #expect(Owner.initials("  ana   silva ") == "AS")
        #expect(Owner.initials("Ana\tSilva") == "AS")
    }

    @Test func aSingleWordGivesItsFirstTwoLetters() {
        #expect(Owner.initials("luisinhoc") == "LU")
        #expect(Owner.initials("a1b2") == "AB")
        #expect(Owner.initials("x") == "X")
    }

    @Test func noNameGivesNoMark() {
        #expect(Owner.initials(nil) == nil)
        #expect(Owner.initials("   ") == nil)
    }

    @Test func theUsersOwnRowsCarryNoMark() {
        #expect(Owner.label(name: "Ana Silva", isMine: true) == nil)
        #expect(Owner.label(name: "Ana Silva", isMine: false) == "AS")
        #expect(Owner.me == "eu")
    }
}
