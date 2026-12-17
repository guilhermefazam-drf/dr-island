import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JiraRowOptionsEncodingTests {
    @Test func encodingRoundTripsInSettingsOrder() {
        let options = JiraRowOptions([.status, .key, .icon])
        #expect(options.encoded == "icon,key,status")
        #expect(JiraRowOptions(encoded: options.encoded) == options)
    }

    @Test func unknownNamesAreIgnoredWhenReadBack() {
        #expect(JiraRowOptions(encoded: " key , nope,points,").shown == [.key, .points])
        #expect(JiraRowOptions(encoded: "").shown.isEmpty)
    }

    @Test func everyElementHasATitle() {
        #expect(JiraRowOptions.Element.allCases.allSatisfy { !$0.title.isEmpty })
        #expect(Set(JiraRowOptions.Element.allCases.map(\.title)).count == JiraRowOptions.Element.allCases.count)
    }

    @Test func templatesHaveTitlesAndUnknownStoredFallsBackToComplete() {
        #expect(JiraRowTemplate.allCases.map(\.title) == ["Simples", "Completo", "Personalizado"])
        #expect(JiraRowTemplate(stored: "xpto") == .complete)
        #expect(JiraRowTemplate(stored: "simples") == .simple)
    }

    @Test(arguments: [(1.0, "1 pt"), (3.0, "3 pts"), (0.5, "0,5 pts"), (0.0, "0 pts"), (2.5, "2,5 pts")])
    func storyPointsLabel(points: Double, text: String) {
        #expect(StoryPointsLabel.text(points) == text)
    }
}
