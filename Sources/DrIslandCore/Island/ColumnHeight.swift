/// How tall the island's columns may grow before they start to scroll.
public enum ColumnHeight {
    /// Left free under the island, so it never reaches the bottom of the screen.
    public static let screenMargin: Double = 40

    /// Everything the screen has left after the rest of the island (`chrome`: header, numbers, footer), and never
    /// less than half the screen.
    public static func maximum(screen: Double, chrome: Double) -> Double {
        max(screen * 0.5, screen - chrome - screenMargin)
    }
}
