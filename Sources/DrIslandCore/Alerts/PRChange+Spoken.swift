import Foundation

extension PRChange {
    /// The alert for VoiceOver: what happened, without the source's code, and the title when the message lacks it.
    public var spoken: String {
        let prefix = "\(kind.origin) - "
        let text = message.hasPrefix(prefix) ? String(message.dropFirst(prefix.count)) : message
        return title.isEmpty || text.contains(title) ? text : "\(text), \(title)"
    }
}
