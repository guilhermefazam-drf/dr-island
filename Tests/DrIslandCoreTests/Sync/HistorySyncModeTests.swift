import Foundation
import Testing

@testable import DrIslandCore

@Suite struct HistorySyncModeTests {
    @Test func modesHaveTitlesAndStableRawValues() {
        #expect(HistorySyncMode.allCases.map(\.rawValue) == ["gist", "oneDrive", "local"])
        #expect(HistorySyncMode.allCases.map(\.title) == ["Gist do GitHub", "OneDrive", "Só neste Mac"])
    }

    @Test func unknownStoredValueIsNotAMode() {
        #expect(HistorySyncMode(rawValue: "dropbox") == nil)
    }
}
