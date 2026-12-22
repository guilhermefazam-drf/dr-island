import Foundation

/// What the usage response says beyond the two windows: extra-usage credits, any promotion and the week split by
/// product. The promotion fields are undocumented (several only have code names) and are `null` while nothing is on
/// offer, so any of them that is filled in is listed by its key, to be shown without guessing its shape.
public struct UsageExtras: Equatable, Sendable {
    public struct ProductShare: Equatable, Sendable {
        public let name: String
        /// Share of the weekly limit spent through this product, 0–100.
        public let percentOfLimit: Double

        public init(name: String, percentOfLimit: Double) {
            self.name = name
            self.percentOfLimit = percentOfLimit
        }
    }

    public var creditsEnabled = false
    /// Credits spent this period, in `currency` (nil when the response does not say).
    public var creditsUsed: Double?
    public var currency: String?
    /// Keys of promotion fields that are filled in (sorted).
    public var promotions: [String] = []
    /// Products with a share of the weekly limit above 0, largest first.
    public var weeklyByProduct: [ProductShare] = []

    public init() {}

    /// Top-level keys that name a promotion or an offer.
    static func isPromotionKey(_ key: String) -> Bool {
        key.contains("promo") || key.hasSuffix("_offer")
    }

    static func parse(_ root: [String: Any]) -> UsageExtras {
        var extras = UsageExtras()
        if let extra = root["extra_usage"] as? [String: Any] {
            extras.creditsEnabled = (extra["is_enabled"] as? Bool) ?? false
            extras.currency = extra["currency"] as? String
        }
        if let used = (root["spend"] as? [String: Any])?["used"] as? [String: Any],
            let minor = (used["amount_minor"] as? NSNumber)?.doubleValue
        {
            let exponent = (used["exponent"] as? NSNumber)?.intValue ?? 2
            extras.creditsUsed = minor / pow(10, Double(exponent))
            extras.currency = extras.currency ?? used["currency"] as? String
        }
        extras.promotions = root.compactMap { key, value in
            guard isPromotionKey(key), !(value is NSNull), (value as? Bool) != false else { return nil }
            return key
        }
        .sorted()
        let rows = ((root["seven_day_breakdown"] as? [String: Any])?["rows"] as? [[String: Any]]) ?? []
        extras.weeklyByProduct = rows.compactMap { row in
            guard let name = row["display_name"] as? String,
                let share = (row["percent_of_limit"] as? NSNumber)?.doubleValue, share > 0
            else { return nil }
            return ProductShare(name: name, percentOfLimit: share)
        }
        .sorted { $0.percentOfLimit > $1.percentOfLimit }
        return extras
    }
}
