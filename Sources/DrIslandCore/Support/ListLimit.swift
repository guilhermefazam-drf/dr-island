/// How many items a list asks for and shows, chosen in the settings (PRs and Jira tasks alike).
public enum ListLimit {
    public static let range = 1...50
    public static let standard = 10
    /// The most a search may return, for readings the user's limit must not cut short.
    public static let most = range.upperBound

    public static func clamped(_ limit: Int) -> Int { min(max(limit, range.lowerBound), range.upperBound) }
}
