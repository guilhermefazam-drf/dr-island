import Foundation

/// Whether what a source shows is still current. A failed reading keeps the last good data on screen, so the island has
/// to say how old it is.
public struct SourceFreshness: Equatable, Sendable {
    public let name: String
    /// The last attempt to read it failed.
    public let failing: Bool
    /// The last good reading; nil when there was none since launch (then nothing old is on screen).
    public let readAt: Date?

    public init(name: String, failing: Bool, readAt: Date?) { self.name = name; self.failing = failing; self.readAt = readAt }

    /// One failed attempt right after a good reading does not make it old.
    static let grace: TimeInterval = 5 * 60

    public func isStale(now: Date) -> Bool { failing && (readAt.map { now.timeIntervalSince($0) > Self.grace } ?? false) }

    /// "há 40 min", "há 3 h", "há 2 dias".
    public static func age(since date: Date, now: Date) -> String {
        let minutes = max(Int(now.timeIntervalSince(date) / 60), 1)
        if minutes < 60 { return "há \(minutes) min" }
        if minutes < 24 * 60 { return "há \(minutes / 60) h" }
        let days = minutes / (24 * 60)
        return days == 1 ? "há 1 dia" : "há \(days) dias"
    }

    /// The header's words when something is old: which source and since when, or that several are. nil when all is current.
    public static func badge(_ sources: [SourceFreshness], now: Date) -> String? {
        let stale = labels(sources, now: now)
        return stale.count > 1 ? "dados antigos" : stale.first
    }

    /// Every old source with its age, for the header's tip.
    public static func tip(_ sources: [SourceFreshness], now: Date) -> String? {
        let stale = labels(sources, now: now)
        return stale.isEmpty ? nil : "Última leitura: " + stale.joined(separator: ", ")
    }

    private static func labels(_ sources: [SourceFreshness], now: Date) -> [String] {
        sources.filter { $0.isStale(now: now) }.compactMap { source in source.readAt.map { "\(source.name) \(age(since: $0, now: now))" } }
    }
}
