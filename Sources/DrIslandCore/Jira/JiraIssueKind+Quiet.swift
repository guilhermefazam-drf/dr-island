import Foundation

extension JiraIssueKind {
    /// In the calm look a type icon is grey, except the bug (red) and the feature (green), which still mean something.
    public var keepsColourWhenQuiet: Bool {
        switch self {
        case .bug, .feature: true
        case .task, .epic, .subtask, .other: false
        }
    }
}
