/// Whether a card of the island is on, as the one switch the user sees. Underneath there can be two reasons for a card
/// to be off: its own option (`showFocus`, `showSprint`…, which also stops its source from being read) and being hidden
/// in the layout (the eye in the island's «Editar» mode). Both stay stored as they always were, so older versions on
/// other Macs keep understanding the synced preferences.
public struct CardSwitch: Equatable, Sendable {
    /// The card's own option; nil for the cards that have none (Claude, pull requests, Jira, the day's summary).
    public var option: Bool?
    /// Hidden in the layout's columns.
    public var hidden: Bool
    /// Bento shows it in the numbers or the footer: being hidden in the columns does not matter there.
    public var heldOutside: Bool

    public init(option: Bool?, hidden: Bool, heldOutside: Bool = false) {
        self.option = option
        self.hidden = hidden
        self.heldOutside = heldOutside
    }

    public var isOn: Bool { (option ?? true) && (heldOutside || !hidden) }

    /// False when nothing the user can do here would take the card away.
    public var canSwitch: Bool { option != nil || !heldOutside }

    /// On clears both reasons to be off. Off uses the card's own option when it has one.
    public func turned(on: Bool) -> CardSwitch {
        var copy = self
        if on {
            if option != nil { copy.option = true }
            copy.hidden = false
        } else if option != nil {
            copy.option = false
        } else {
            copy.hidden = true
        }
        return copy
    }

    /// The eye on an «Editar» tile: it only hides the card from the columns, or brings it back whatever took it away.
    public var eyeToggled: CardSwitch {
        if hidden || option == false { return turned(on: true) }
        var copy = self
        copy.hidden = true
        return copy
    }
}
