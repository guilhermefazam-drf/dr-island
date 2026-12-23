import Foundation

/// When the island follows the pointer.
public enum HoverRule {
    /// With «Abrir ao passar o rato» off, an island the pointer opened has nothing left to close it, so it closes at once.
    /// One held open by the shortcut or the briefing (`pinned`) stays.
    public static func closesWhenHoverIsOff(expandOnHover: Bool, expanded: Bool, previewing: Bool, pinned: Bool) -> Bool {
        !expandOnHover && expanded && !previewing && !pinned
    }
}
