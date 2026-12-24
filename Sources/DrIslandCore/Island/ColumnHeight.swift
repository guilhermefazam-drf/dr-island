/// How tall the island's columns may grow before they start to scroll.
public enum ColumnHeight {
    /// The most of the screen the whole island takes.
    public static let screenShare: Double = 0.7
    /// The columns never get less than this, however tall the rest of the island is.
    public static let minimum: Double = 240

    /// The island's share of the screen minus the rest of it (`chrome`: header, numbers, footer).
    public static func maximum(screen: Double, chrome: Double) -> Double {
        max(minimum, screen * screenShare - chrome)
    }
}
