import Foundation

/// The Jira task a PR is for, as its row shows it.
public struct LinkedTask: Equatable, Sendable {
    public let key: String
    public let url: URL
    /// The task itself, when it is one of those already read (nil: only its key is known).
    public let task: JiraTask?

    /// «APP-512 · Simulador de crédito», then its state.
    public var tip: String {
        guard let task else { return "Abrir \(key) no Jira" }
        let state = [task.isBlocked ? "Bloqueada" : nil, "Estado: " + task.status, task.assignee.map { "de \($0)" }]
        return "\(key) · \(task.summary)\n" + state.compactMap { $0 }.joined(separator: " · ")
    }

    public var spoken: String { ["task \(key)", task?.status].compactMap { $0 }.joined(separator: ", ") }
}

/// Finds the task of a PR by the key in its title: the other way round of `LinkedPullRequests`. Only uses what was
/// already read from Jira.
public struct LinkedTasks: Sendable {
    private let tasks: [String: JiraTask]
    private let projects: Set<Substring>
    private let site: URL?

    /// `site`: Jira's address, for the tasks that are not in `tasks`; nil links only the known ones.
    public init(tasks: [JiraTask] = [], site: URL? = nil) {
        self.tasks = Dictionary(tasks.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        projects = Set(tasks.map { Self.project($0.key) })
        self.site = site
    }

    /// The first known task the title names; else a key that starts it or is of a known project («SHA-256» in the middle
    /// of a title looks like a key, but is not one).
    public func link(for title: String) -> LinkedTask? {
        let keys = JiraKeys.extract(from: title)
        if let task = keys.lazy.compactMap({ tasks[$0] }).first { return LinkedTask(key: task.key, url: task.url, task: task) }
        guard let site, let key = keys.first(where: { projects.contains(Self.project($0)) || Self.leads(title, $0) }) else { return nil }
        return LinkedTask(key: key, url: site.appendingPathComponent("browse/\(key)"), task: nil)
    }

    /// The title without the key that starts it («TEP-1 - Corrigir…», «[TEP-1] Corrigir…»), which the row shows apart.
    public static func title(_ title: String, without key: String) -> String {
        guard leads(title, key), let range = title.range(of: key) else { return title }
        let rest = title[range.upperBound...].drop { $0.isWhitespace || "])-–—:·|/".contains($0) }
        return rest.isEmpty ? title : String(rest)
    }

    private static func leads(_ title: String, _ key: String) -> Bool {
        let start = title.drop { $0.isWhitespace || $0 == "[" || $0 == "(" }
        return start.hasPrefix(key) && start.dropFirst(key.count).first?.isNumber != true
    }

    private static func project(_ key: String) -> Substring { key.prefix { $0 != "-" } }
}
