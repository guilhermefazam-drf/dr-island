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
        let p = IslandTheme.neutro.palette
        #expect(p.mark(for: RowEmphasis(tone: .success)) == nil)
        #expect(p.mark(for: RowEmphasis(tone: .neutral)) == nil)
    }

    @Test func dangerWinsOverAttention() {
        #expect(max(RowEmphasis.attention, .danger) == .danger)
        #expect(max(RowEmphasis.none, .attention) == .attention)
    }

    @Test func markColours() {
        let p = IslandTheme.neutro.palette
        #expect(p.mark(for: .danger) == p.red)
        #expect(p.mark(for: .attention) == p.accent)
    }

    @Test func quietToneColoursUseTheAccent() {
        let p = IslandTheme.neutro.palette
        #expect(p.toneColor(.warning) == p.accent)
        #expect(p.toneColor(.info) == p.accent)
        #expect(p.toneColor(.critical) == p.red)
        #expect(p.toneColor(.success) == p.green)
        #expect(p.toneColor(.neutral) == p.neutral)
    }

    @Test func otherThemesKeepTheirToneColours() {
        let p = IslandTheme.classico.palette
        #expect(p.toneColor(.warning) == p.amber)
        #expect(p.toneColor(.info) == p.info)
        #expect(p.toneColor(.critical) == p.red)
    }

    @Test func pullRequestEmphasis() {
        #expect(RowEmphasis.pullRequest(flagged: true, ciFailing: false, change: .info, reviewReason: nil) == .danger)
        #expect(RowEmphasis.pullRequest(flagged: false, ciFailing: true, change: nil, reviewReason: nil) == .danger)
        #expect(RowEmphasis.pullRequest(flagged: false, ciFailing: false, change: .info, reviewReason: nil) == .attention)
        #expect(RowEmphasis.pullRequest(flagged: false, ciFailing: false, change: nil, reviewReason: .warning) == .attention)
    }

    @Test func plainReviewRequestHasNoDot() {
        #expect(RowEmphasis.pullRequest(flagged: false, ciFailing: false, change: nil, reviewReason: nil) == RowEmphasis.none)
        #expect(RowEmphasis.pullRequest(flagged: false, ciFailing: false, change: nil, reviewReason: .info) == RowEmphasis.none)
        #expect(RowEmphasis.pullRequest(flagged: false, ciFailing: false, change: nil, reviewReason: .success) == RowEmphasis.none)
    }
}
