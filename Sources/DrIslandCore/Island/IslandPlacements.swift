import Foundation

/// The saved placements, one per screen (`NSScreen.stableID`), stored as JSON in the settings.
public enum IslandPlacements {
    public static func decode(_ json: String?) -> [String: IslandPlacement] {
        json.flatMap { $0.data(using: .utf8) }.flatMap { try? JSONDecoder().decode([String: IslandPlacement].self, from: $0) } ?? [:]
    }

    public static func encode(_ map: [String: IslandPlacement]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(map)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }

    /// Saves `placement` for the screen; nil or the top centre removes it, so the screen is back to the default.
    public static func setting(
        _ placement: IslandPlacement?, for screenID: String, in map: [String: IslandPlacement]
    ) -> [String: IslandPlacement] {
        var copy = map
        if let placement, !placement.isCentred { copy[screenID] = placement } else { copy[screenID] = nil }
        return copy
    }
}
