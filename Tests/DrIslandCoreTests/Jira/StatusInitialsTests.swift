import Testing

@testable import DrIslandCore

@Suite struct StatusInitialsTests {
    @Test(arguments: [
        ("In Dev", "ID"), ("In Progress", "IP"), ("Em Progresso", "EP"), ("In QA testing", "IQT"), ("Ready 2 Dev", "R2D"),
        ("WT 4 QA test", "W4QT"), ("Em revisão", "ER"), ("em curso", "EC"), ("À espera", "ÀE"),
    ])
    func takesTheInitialOfEachWord(status: String, initials: String) {
        #expect(StatusInitials.text(status) == initials)
    }

    @Test(arguments: [("Done", "D"), ("QA", "QA"), ("Concluído", "C")])
    func aSingleWordIsItsInitialUnlessItIsShort(status: String, initials: String) {
        #expect(StatusInitials.text(status) == initials)
    }

    @Test(arguments: [("To-Do", "TD"), ("Review / QA", "RQ"), ("  In   Review ", "IR"), ("(WIP) Dev", "WD")])
    func ignoresPunctuationAndExtraSpaces(status: String, initials: String) {
        #expect(StatusInitials.text(status) == initials)
    }

    @Test func aNameWithNoLettersIsKept() {
        #expect(StatusInitials.text("🚀") == "🚀")
        #expect(StatusInitials.text("") == "")
    }
}
