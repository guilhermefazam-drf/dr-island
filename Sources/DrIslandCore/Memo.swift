import Foundation

/// Remembers the last value computed from a key, so a view body that reads the same stored JSON many times per render
/// decodes it once and again only when the key changes (or, with `maxAge`, when the value is older than that).
public final class Memo<Key: Equatable, Value> {
    public let maxAge: TimeInterval?
    private var key: Key?
    private var value: Value?
    private var computedAt = Date.distantPast

    public init(maxAge: TimeInterval? = nil) {
        self.maxAge = maxAge
    }

    public func value(for key: Key, now: Date = Date(), _ compute: (Key) -> Value) -> Value {
        if let value, self.key == key, maxAge.map({ now.timeIntervalSince(computedAt) < $0 }) ?? true { return value }
        let fresh = compute(key)
        self.key = key
        value = fresh
        computedAt = now
        return fresh
    }
}
