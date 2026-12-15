import Foundation

/// How the Jira and Sprint cards order their tasks (Settings → Jira → «Ordenar tasks por»).
public enum JiraTaskSort: String, CaseIterable, Sendable {
    /// Highest priority first; ties go to the most recently updated.
    case priority
    /// The order the team dragged the issues into on the board (Jira's Rank); tasks without one go last.
    case board
    /// In progress, then to do, then waiting on someone else (review, test, approval).
    case status
    /// Most recently changed first.
    case updated

    /// The settings label.
    public var title: String {
        switch self {
        case .priority: "Prioridade"
        case .board: "Ordem do board"
        case .status: "Estado"
        case .updated: "Atualizadas recentemente"
        }
    }

    /// Unknown stored values (or none) fall back to the default, priority.
    public init(stored: String?) { self = stored.flatMap(Self.init(rawValue:)) ?? .priority }

    /// `true`/`false` when `a` and `b` are in a definite order, nil when they tie (the caller keeps their original order).
    func ordered(_ a: JiraTask, _ b: JiraTask) -> Bool? {
        switch self {
        case .priority:
            let (pa, pb) = (Self.priorityRank(a.priority), Self.priorityRank(b.priority))
            if pa != pb { return pa < pb }
            return Self.newerFirst(a.updated, b.updated)
        case .board:
            switch (a.rank, b.rank) {
            case let (x?, y?) where x != y: return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return nil
            }
        case .status:
            let (sa, sb) = (Self.statusRank(a), Self.statusRank(b))
            if sa != sb { return sa < sb }
            let (pa, pb) = (Self.priorityRank(a.priority), Self.priorityRank(b.priority))
            return pa != pb ? pa < pb : nil
        case .updated:
            return Self.newerFirst(a.updated, b.updated)
        }
    }

    private static func newerFirst(_ a: Date?, _ b: Date?) -> Bool? {
        switch (a, b) {
        case let (x?, y?) where x != y: return x > y
        case (_?, nil): return true
        case (nil, _?): return false
        default: return nil
        }
    }

    /// 0 = most urgent. Jira's default names, the older Blocker…Trivial scheme and Portuguese names; an unknown or
    /// missing priority counts as medium.
    public static func priorityRank(_ name: String?) -> Int {
        let key = (name ?? "").folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .lowercased().trimmingCharacters(in: .whitespaces)
        switch key {
        case "blocker", "bloqueante", "urgent", "urgente": return 0
        case "highest", "critical", "critica", "muito alta", "altissima": return 1
        case "high", "major", "alta", "importante": return 2
        case "low", "minor", "baixa": return 4
        case "lowest", "trivial", "muito baixa", "baixissima": return 5
        default: return 3
        }
    }

    /// 0 = in progress (the user's hands), 1 = to do, 2 = waiting on others (review, test, QA, approval), 3 = done.
    static func statusRank(_ task: JiraTask) -> Int {
        switch task.category {
        case .done: return 3
        case .todo: return 1
        case .inProgress:
            let name = task.status.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).lowercased()
            let waiting = ["review", "revis", "test", "qa", "valida", "approv", "aprova", "homolog"].contains { name.contains($0) }
            return waiting ? 2 : 0
        }
    }
}
