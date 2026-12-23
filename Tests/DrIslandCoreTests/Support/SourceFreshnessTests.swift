import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SourceFreshnessTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func source(_ name: String = "GitHub", failing: Bool = true, minutesAgo: Double?) -> SourceFreshness {
        SourceFreshness(name: name, failing: failing, readAt: minutesAgo.map { now.addingTimeInterval(-$0 * 60) })
    }

    @Test func onlyAFailingSourceWithOldDataIsStale() {
        #expect(source(minutesAgo: 40).isStale(now: now))
        #expect(!source(failing: false, minutesAgo: 40).isStale(now: now))
        // One failed attempt does not make a reading of two minutes ago old.
        #expect(!source(minutesAgo: 2).isStale(now: now))
        // Never read: there is nothing old on screen, and the card says what is wrong.
        #expect(!source(minutesAgo: nil).isStale(now: now))
    }

    @Test func ageIsShort() {
        func age(_ minutes: Double) -> String { SourceFreshness.age(since: now.addingTimeInterval(-minutes * 60), now: now) }
        #expect(age(0.2) == "há 1 min")
        #expect(age(40) == "há 40 min")
        #expect(age(119) == "há 1 h")
        #expect(age(60 * 25) == "há 1 dia")
        #expect(age(60 * 72) == "há 3 dias")
    }

    @Test func theBadgeNamesTheSourceOrSaysSeveralAreOld() {
        #expect(SourceFreshness.badge([source(failing: false, minutesAgo: 1)], now: now) == nil)
        let onlyGitHub = [source(minutesAgo: 40), source("Jira", failing: false, minutesAgo: 1)]
        #expect(SourceFreshness.badge(onlyGitHub, now: now) == "GitHub há 40 min")
        #expect(SourceFreshness.badge([source(minutesAgo: 40), source("Jira", minutesAgo: 90)], now: now) == "dados antigos")
    }

    @Test func theTipListsEverySourceThatIsOld() {
        let sources = [source(minutesAgo: 40), source("Jira", minutesAgo: 90), source("Claude", failing: false, minutesAgo: 1)]
        #expect(SourceFreshness.tip(sources, now: now) == "Última leitura: GitHub há 40 min, Jira há 1 h")
        #expect(SourceFreshness.tip([sources[2]], now: now) == nil)
    }
}
