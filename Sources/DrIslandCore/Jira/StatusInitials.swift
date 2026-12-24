/// A Jira status as the row's badge shows it: the initial of each word («In Progress» → «IP», «Ready 2 Dev» → «R2D»).
public enum StatusInitials {
    public static func text(_ status: String) -> String {
        let words = status.split { !$0.isLetter && !$0.isNumber }
        // One short word («QA») says more whole than cut to a letter.
        if words.count == 1, words[0].count <= 3 { return words[0].uppercased() }
        let initials = words.compactMap(\.first).map { $0.uppercased() }.joined()
        return initials.isEmpty ? status : initials
    }
}
