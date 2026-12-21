import Testing

@testable import DrIslandCore

@Suite struct RowEmphasisTests {
    @Test func toneMapsToEmphasis() {
        #expect(RowEmphasis(tone: .critical) == .danger)
        #expect(RowEmphasis(tone: .warning) == .attention)
        #expect(RowEmphasis(tone: .info) == .attention)
        #expect(RowEmphasis(tone: .success) == RowEmphasis.none)
        #expect(RowEmphasis(tone: .neutral) == RowEmphasis.none)
    }

    @Test func calmToneHasNoMark() {
        let p = IslandTheme.calma.palette
        #expect(p.mark(for: RowEmphasis(tone: .success)) == nil)
        #expect(p.mark(for: RowEmphasis(tone: .neutral)) == nil)
    }

    @Test func dangerWinsOverAttention() {
        #expect(max(RowEmphasis.attention, .danger) == .danger)
        #expect(max(RowEmphasis.none, .attention) == .attention)
    }

    @Test func markColours() {
        let p = IslandTheme.calma.palette
        #expect(p.mark(for: .danger) == p.red)
        #expect(p.mark(for: .attention) == p.accent)
    }
}
