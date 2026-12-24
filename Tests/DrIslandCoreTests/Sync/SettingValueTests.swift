import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SettingValueTests {
    private func roundTrip(_ value: SettingValue) throws -> SettingValue {
        try JSONDecoder().decode(SettingValue.self, from: JSONEncoder().encode(value))
    }

    @Test func eachKindIsTaggedSoNumbersKeepTheirKind() throws {
        #expect(String(decoding: try JSONEncoder().encode(SettingValue.int(3)), as: UTF8.self) == #"{"int":3}"#)
        #expect(String(decoding: try JSONEncoder().encode(SettingValue.bool(true)), as: UTF8.self) == #"{"bool":true}"#)
        for value: SettingValue in [.bool(false), .int(3), .double(0.5), .double(2), .string("grafite")] {
            #expect(try roundTrip(value) == value)
        }
    }

    @Test func anUnknownTagDoesNotDecode() {
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(SettingValue.self, from: Data(#"{"date":1}"#.utf8)) }
        #expect(throws: DecodingError.self) { try JSONDecoder().decode(SettingValue.self, from: Data("{}".utf8)) }
    }

    @Test func sameKindIgnoresTheValue() {
        #expect(SettingValue.int(1).isSameKind(as: .int(9)))
        #expect(SettingValue.string("a").isSameKind(as: .string("b")))
        #expect(SettingValue.bool(true).isSameKind(as: .bool(false)))
        #expect(SettingValue.double(1).isSameKind(as: .double(2)))
        #expect(!SettingValue.int(1).isSameKind(as: .double(1)))
        #expect(!SettingValue.bool(true).isSameKind(as: .string("true")))
    }
}
