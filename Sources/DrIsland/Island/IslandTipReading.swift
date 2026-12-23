/// What a tip is to VoiceOver.
enum IslandTipReading {
    /// The view's name: icons and shapes, which have no text.
    case label
    /// Read after the view's own text.
    case hint
    /// Not read: the view sets its own label.
    case nothing
}
