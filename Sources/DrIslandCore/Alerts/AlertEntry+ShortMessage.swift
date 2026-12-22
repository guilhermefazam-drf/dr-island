import Foundation

extension AlertEntry {
    /// The message without its origin in front («GIT - CI passou: #2649» → «CI passou: #2649»).
    public var shortMessage: String {
        let prefix = kind.origin + " - "
        return message.hasPrefix(prefix) ? String(message.dropFirst(prefix.count)) : message
    }
}
