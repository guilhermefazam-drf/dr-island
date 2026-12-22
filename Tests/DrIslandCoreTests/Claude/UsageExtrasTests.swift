import Foundation
import Testing

@testable import DrIslandCore

@Suite struct UsageExtrasTests {
    private func parse(_ json: String) throws -> Usage { try UsageParser.parse(Data(json.utf8)) }

    @Test func creditsAreReadFromSpend() throws {
        let usage = try parse(
            #"{"five_hour":null,"extra_usage":{"is_enabled":true,"currency":"EUR"},"spend":{"used":{"amount_minor":125,"currency":"EUR","exponent":2}}}"#
        )
        #expect(usage.extras.creditsEnabled)
        #expect(usage.extras.creditsUsed == 1.25)
        #expect(usage.extras.currency == "EUR")
    }

    @Test func creditsOffWhenMissingOrDisabled() throws {
        #expect(try parse(#"{"five_hour":null}"#).extras.creditsEnabled == false)
        #expect(try parse(#"{"extra_usage":{"is_enabled":false}}"#).extras.creditsEnabled == false)
    }

    @Test func nullPromotionFieldsAreIgnored() throws {
        let usage = try parse(#"{"promo_credits":null,"omelette_promotional":null,"amber_cistern_offer":null,"tangelo":null}"#)
        #expect(usage.extras.promotions.isEmpty)
    }

    @Test func filledPromotionFieldsAreListed() throws {
        let usage = try parse(#"{"promo_credits":{"amount":5},"omelette_promotional":true,"amber_cistern_offer":false,"tangelo":{"x":1}}"#)
        #expect(usage.extras.promotions == ["omelette_promotional", "promo_credits"])
    }

    @Test func weeklyBreakdownByProduct() throws {
        let usage = try parse(
            #"{"seven_day_breakdown":{"rows":[{"display_name":"Claude Code","percent_of_limit":2},{"display_name":"Conversas","percent_of_limit":0}]}}"#
        )
        #expect(usage.extras.weeklyByProduct == [UsageExtras.ProductShare(name: "Claude Code", percentOfLimit: 2)])
    }
}

@Suite struct WeeklyResetTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func resetBeforeItsDateIsEarly() {
        let previous = now.addingTimeInterval(3 * 86400)
        let new = now.addingTimeInterval(7 * 86400)
        #expect(WeeklyReset.isEarly(previous: previous, new: new, now: now))
    }

    @Test func normalRolloverIsNotEarly() {
        let previous = now.addingTimeInterval(-600)
        #expect(!WeeklyReset.isEarly(previous: previous, new: now.addingTimeInterval(7 * 86400), now: now))
    }

    @Test func sameDateOrSmallDriftIsNotEarly() {
        let previous = now.addingTimeInterval(3 * 86400)
        #expect(!WeeklyReset.isEarly(previous: previous, new: previous, now: now))
        #expect(!WeeklyReset.isEarly(previous: previous, new: previous.addingTimeInterval(1800), now: now))
    }

    @Test func missingDatesAreNotEarly() {
        #expect(!WeeklyReset.isEarly(previous: nil, new: now, now: now))
        #expect(!WeeklyReset.isEarly(previous: now.addingTimeInterval(86400), new: nil, now: now))
    }
}
