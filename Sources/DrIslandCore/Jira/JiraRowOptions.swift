import Foundation

/// What a Jira task row shows besides its title, as chosen in Settings → Jira for the Jira card.
public struct JiraRowOptions: Equatable, Sendable {
    /// One part of the row, in the order the settings list them.
    public enum Element: String, CaseIterable, Sendable {
        case icon, key, priority, points, pullRequest, status, avatar

        /// The settings label.
        public var title: String {
            switch self {
            case .icon: "Ícone (bloqueio, sprint goal ou tipo)"
            case .key: "Chave"
            case .priority: "Prioridade"
            case .points: "Story points"
            case .pullRequest: "PR ligado (chave no título do PR)"
            case .status: "Estado"
            case .avatar: "Responsável"
            }
        }
    }

    public var shown: Set<Element>

    public init(_ shown: Set<Element>) { self.shown = shown }

    public func shows(_ element: Element) -> Bool { shown.contains(element) }

    /// The row as the Backlog card draws it: everything but the story points.
    public static let standard = JiraRowOptions(Set(Element.allCases).subtracting([.points]))

    /// Comma-separated element names, for UserDefaults (unknown names are ignored when read back).
    public var encoded: String { Element.allCases.filter(shown.contains).map(\.rawValue).joined(separator: ",") }

    public init(encoded: String) {
        shown = Set(encoded.split(separator: ",").compactMap { Element(rawValue: $0.trimmingCharacters(in: .whitespaces)) })
    }
}

/// A named set of row options; changing one switch by hand makes it «Personalizado».
public enum JiraRowTemplate: String, CaseIterable, Sendable {
    case simple = "simples", complete = "completo", custom = "personalizado"

    public var title: String {
        switch self {
        case .simple: "Simples"
        case .complete: "Completo"
        case .custom: "Personalizado"
        }
    }

    /// The template's fixed options; nil for «Personalizado», which uses the user's own.
    public var options: JiraRowOptions? {
        switch self {
        case .simple: JiraRowOptions([.icon, .key, .status, .avatar])
        case .complete: JiraRowOptions(Set(JiraRowOptions.Element.allCases))
        case .custom: nil
        }
    }

    /// The options in effect: the template's, or `custom` for «Personalizado».
    public func resolved(custom: JiraRowOptions) -> JiraRowOptions { options ?? custom }

    /// The template that `options` matches, «Personalizado» when none does.
    public static func matching(_ options: JiraRowOptions) -> JiraRowTemplate {
        allCases.first { $0.options == options } ?? .custom
    }

    /// Unknown stored values fall back to «Completo».
    public init(stored: String) { self = JiraRowTemplate(rawValue: stored) ?? .complete }
}

/// Story points: the number alone in the row's badge («3», «0,5», «n/a» with no estimate), with the unit in its tip and for VoiceOver («3 pts»).
public enum StoryPointsLabel {
    /// The badge of a task with no estimate: not «0», which is an estimate too.
    public static let missing = "n/a"

    public static func badge(_ points: Double?) -> String { points.map(number) ?? missing }

    public static func number(_ points: Double) -> String {
        points.rounded() == points ? String(Int(points)) : String(format: "%g", points).replacingOccurrences(of: ".", with: ",")
    }

    public static func text(_ points: Double) -> String { number(points) + (points == 1 ? " pt" : " pts") }
}
