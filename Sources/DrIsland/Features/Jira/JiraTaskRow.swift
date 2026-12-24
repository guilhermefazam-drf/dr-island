import AppKit
import DrIslandCore
import SwiftUI

/// One Jira task: an icon (blocked, else sprint goal, else the type), its key, story points and summary, then what
/// changed, its priority, PR, status and owner, all in one line: the summary gets the room the rest leaves. Each part but
/// the summary can be hidden (`JiraRowOptions`).
struct JiraTaskRow: View {
    let task: JiraTask
    /// The unseen change on this task (nil with row alerts off).
    let change: PRChange?
    let isMine: Bool
    /// What the row shows besides the title (Settings → Jira, for the Jira and Sprint cards); the Backlog uses `.standard`.
    var options: JiraRowOptions = .standard
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.listBadgeWidth) private var badgeWidth
    @Environment(\.linkedPullRequests) private var linkedPullRequests

    var body: some View {
        Button {
            NSWorkspace.shared.open(task.url)
        } label: {
            row
        }
        .buttonStyle(.plain)
        .islandTip((task.isSprintGoal ? "Sprint goal · " : "") + (task.issueType.map { "\($0) · " } ?? "") + task.summary, reads: .nothing)
        .accessibilityLabel(task.spoken(change: change, linked: linked))
    }

    private var row: some View {
        ListRow(
            key: options.shows(.key) ? task.key : nil, title: task.summary, keySpacing: 4, tint: tint,
            mark: palette.mark(for: emphasis).map(Color.init)
        ) {
            kindIcon
        } afterKey: {
            pointsBadge
        } trailing: {
            if options.shows(.priority) { priorityIcon }
            if let changeText { Pill(changeText.text, changeText.color) }
            if options.shows(.pullRequest) { LinkedPRBadge(prs: linked) }
            // A blocked task has the block icon instead (its status is in the icon's tip).
            if options.shows(.status) && !task.isBlocked { TaskStatusBadge(task: task) }
            if options.shows(.avatar) { Avatar(name: task.assignee, isMine: isMine) }
        }
    }

    /// Story points: dimmed «n/a» without an estimate.
    @ViewBuilder private var pointsBadge: some View {
        if options.shows(.points) {
            RowBadge(StoryPointsLabel.badge(task.storyPoints), Color(palette.textSecondary), width: badgeWidth)
                .opacity(task.storyPoints == nil ? 0.55 : 1)
                .islandTip(task.storyPoints.map { "Story points: " + StoryPointsLabel.number($0) } ?? "Sem story points")
        }
    }

    private var linked: [PullRequest] { linkedPullRequests[task.key] ?? [] }

    private var changeText: (text: String, color: Color)? {
        change.map { ($0.kind == .jiraStatus ? "novo estado" : $0.label, $0.tone.color(in: palette)) }
    }

    @ViewBuilder private var kindIcon: some View {
        // Always the same width, so a type with no icon does not shift the key and title.
        if options.shows(.icon) {
            Group {
                if task.isBlocked {
                    // Blocked wins over the type: it is what matters about the task right now.
                    Image(systemName: "nosign").font(.system(size: CGFloat(metrics.metaSize), weight: .bold)).foregroundStyle(
                        Color(palette.red)
                    )
                    .islandTip(
                        ["Bloqueada", task.status, task.issueType].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
                    )
                } else if task.isSprintGoal {
                    // Then the sprint goal, in place of its old tag; the type stays in the tip.
                    Image(systemName: "star.fill").font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(
                        Color(palette.amber)
                    )
                    .islandTip("Sprint goal" + (task.issueType.map { " · \($0)" } ?? ""))
                } else if let symbol = Self.kindSymbol(task.kind, palette) {
                    Image(systemName: symbol.name).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(symbol.color)
                        .islandTip(task.issueType ?? "")
                } else {
                    Color.clear
                }
            }
            .frame(width: metrics.type(14))
        }
    }

    @ViewBuilder private var priorityIcon: some View {
        if let symbol = Self.prioritySymbol(task.priority, palette) {
            Image(systemName: symbol.name).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(symbol.color)
                .islandTip("Prioridade: " + (task.priority ?? ""))
        }
    }

    /// The calm look's dot: red when blocked, otherwise the unseen change's tone. The sprint goal keeps its star only.
    private var emphasis: RowEmphasis {
        if task.isBlocked { return .danger }
        if let change { return RowEmphasis(tone: change.tone) }
        return .none
    }

    private var tint: Color? {
        if let change { return change.tone.color(in: palette).opacity(0.16) }
        if task.isBlocked { return Color(palette.red).opacity(0.12) }
        if task.isSprintGoal { return Color(palette.amber).opacity(0.13) }
        return nil
    }

    /// In the calm look the type icons are grey, except a bug and a feature.
    private static func kindSymbol(_ kind: JiraIssueKind, _ palette: IslandPalette) -> (name: String, color: Color)? {
        let symbol = toneKindSymbol(kind, palette)
        guard palette.quietChrome, !kind.keepsColourWhenQuiet else { return symbol }
        return symbol.map { ($0.name, Color(palette.textTertiary)) }
    }

    /// A bug gets the bug icon in red; the other types a quiet icon so the list stays scannable.
    private static func toneKindSymbol(_ kind: JiraIssueKind, _ palette: IslandPalette) -> (name: String, color: Color)? {
        switch kind {
        case .bug: return ("ladybug.fill", Color(palette.red))
        case .feature: return ("sparkles", Color(palette.green))
        case .task: return ("checkmark.square", Color(palette.info))
        case .epic: return ("bolt.fill", Color(palette.purple))
        case .subtask: return ("arrow.turn.down.right", Color(palette.neutral))
        case .other: return nil
        }
    }

    /// In the calm look every type and priority icon is the same quiet grey.
    private static func prioritySymbol(_ priority: String?, _ palette: IslandPalette) -> (name: String, color: Color)? {
        let symbol = tonePrioritySymbol(priority, palette)
        return palette.quietChrome ? symbol.map { ($0.name, Color(palette.textTertiary)) } : symbol
    }

    private static func tonePrioritySymbol(_ priority: String?, _ palette: IslandPalette) -> (name: String, color: Color)? {
        switch priority?.lowercased() {
        case "highest", "blocker", "critical": return ("chevron.up.2", Color(palette.red))
        case "high", "major": return ("chevron.up", Color(palette.amber))
        case "low", "minor": return ("chevron.down", Color(palette.accent))
        case "lowest", "trivial": return ("chevron.down.2", Color(palette.accent))
        default: return nil
        }
    }
}
