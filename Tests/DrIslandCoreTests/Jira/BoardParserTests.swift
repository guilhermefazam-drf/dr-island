import Foundation
import Testing

@testable import DrIslandCore

@Suite struct BoardParserTests {
    @Test func parsesAPageAndTheLastFlag() throws {
        let json = #"{"isLast":false,"values":[{"id":1,"name":"Core"},{"id":2,"name":"Web"},{"id":"x","name":"bad"},{"id":3}]}"#
        let page = try #require(BoardParser.parse(Data(json.utf8)))
        #expect(page.boards == [JiraBoard(id: 1, name: "Core"), JiraBoard(id: 2, name: "Web")])
        #expect(!page.isLast)
    }

    @Test func missingLastFlagMeansLast() throws {
        #expect(try #require(BoardParser.parse(Data(#"{"values":[]}"#.utf8))).isLast)
    }

    @Test func invalidPayloadIsNil() {
        #expect(BoardParser.parse(Data("nope".utf8)) == nil)
        #expect(BoardParser.parse(Data(#"{"other":1}"#.utf8)) == nil)
    }

    @Test func idsSurviveTheSettingRoundTrip() {
        #expect(BoardParser.parseIDs("483, 846;x 12") == [483, 846, 12])
        #expect(BoardParser.parseIDs("").isEmpty)
        #expect(BoardParser.format([846, 12, 483]) == "12,483,846")
        #expect(BoardParser.parseIDs(BoardParser.format([5, 1])) == [1, 5])
    }
}
