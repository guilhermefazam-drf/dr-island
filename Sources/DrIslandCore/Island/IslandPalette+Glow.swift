extension IslandPalette {
    /// The gradient of the closed island, left to right: the base of the border and the music bars. Never a state: the
    /// green/amber/red of Claude's usage is drawn over it. The calm look gets the same colours, greyed.
    public var glow: [ThemeColor] {
        quietChrome ? [accent, ThemeColor(0x8A7DBE), ThemeColor(0xBE7A9B)] : [accent, purple, pink]
    }

    /// The glow's colour at `position` (0…1) along the gradient.
    public func glow(at position: Double) -> ThemeColor {
        let stops = glow
        let place = min(max(position, 0), 1) * Double(stops.count - 1)
        let index = min(Int(place), stops.count - 2)
        return stops[index].mixed(with: stops[index + 1], amount: place - Double(index))
    }
}
