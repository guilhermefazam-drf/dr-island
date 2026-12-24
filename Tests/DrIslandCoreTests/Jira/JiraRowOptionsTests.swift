import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JiraRowOptionsTests {
    @Test func templatesHaveTheirElements() {
        #expect(JiraRowTemplate.simple.options == JiraRowOptions([.icon, .key, .status, .avatar]))
        #expect(JiraRowTemplate.complete.options?.shown == Set(JiraRowOptions.Element.allCases))
        #expect(JiraRowTemplate.custom.options == nil)
        #expect(!JiraRowOptions.standard.shows(.points) && JiraRowOptions.standard.shows(.priority))
    }

    @Test func customResolvesToTheUsersOwn() {
        let mine = JiraRowOptions([.key, .points])
        #expect(JiraRowTemplate.custom.resolved(custom: mine) == mine)
        #expect(JiraRowTemplate.simple.resolved(custom: mine) == JiraRowTemplate.simple.options)
    }

    @Test func matchingFindsTheTemplateOrCustom() {
        #expect(JiraRowTemplate.matching(JiraRowOptions([.icon, .key, .status, .avatar])) == .simple)
        #expect(JiraRowTemplate.matching(JiraRowOptions(Set(JiraRowOptions.Element.allCases))) == .complete)
        #expect(JiraRowTemplate.matching(JiraRowOptions([.key])) == .custom)
    }

    @Test func encodingRoundTripsAndIgnoresUnknownNames() {
        let options = JiraRowOptions([.avatar, .points, .icon])
        #expect(options.encoded == "icon,points,avatar")
        #expect(JiraRowOptions(encoded: options.encoded) == options)
        #expect(JiraRowOptions(encoded: "key, nope ,status") == JiraRowOptions([.key, .status]))
        #expect(JiraRowOptions(encoded: "").shown.isEmpty)
    }

    @Test func unknownStoredTemplateIsComplete() {
        #expect(JiraRowTemplate(stored: "simples") == .simple)
        #expect(JiraRowTemplate(stored: "x") == .complete)
    }

    @Test(arguments: [(3.0, "3 pts"), (1.0, "1 pt"), (0.5, "0,5 pts"), (13.0, "13 pts"), (2.5, "2,5 pts")])
    func formatsPoints(points: Double, text: String) {
        #expect(StoryPointsLabel.text(points) == text)
    }

    @Test(arguments: [(3.0, "3"), (1.0, "1"), (0.5, "0,5"), (13.0, "13"), (0.0, "0")])
    func theBadgeHasTheNumberAlone(points: Double, text: String) {
        #expect(StoryPointsLabel.number(points) == text)
        #expect(StoryPointsLabel.badge(points) == text)
    }

    @Test func aTaskWithNoEstimateIsNotAZero() {
        #expect(StoryPointsLabel.badge(nil) == "n/a")
    }

    @Test func parsesStoryPoints() throws {
        let json =
            #"{"issues":[{"key":"A-1","fields":{"summary":"x","customfield_10016":5}},{"key":"A-2","fields":{"summary":"y","customfield_10016":0.5}},{"key":"A-3","fields":{"summary":"z","customfield_10016":null}}]}"#
        let site = URL(string: "https://acme.atlassian.net")!
        let tasks = try JiraParser.parseTasks(Data(json.utf8), site: site, pointsField: "customfield_10016")
        #expect(tasks.map(\.storyPoints) == [5, 0.5, nil])
        #expect(try JiraParser.parseTasks(Data(json.utf8), site: site).allSatisfy { $0.storyPoints == nil })
    }

    @Test func searchAsksForThePointsField() {
        let url = JiraClient.searchURL(
            site: URL(string: "https://acme.atlassian.net")!, jql: "x", maxResults: 5, extraFields: ["customfield_10016"])
        #expect(url?.absoluteString.contains("customfield_10016") == true)
    }
}
