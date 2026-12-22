import AppKit
import DrIslandCore
import SwiftUI

/// Jira key → the open PRs that name it, for the task rows (set once by `IslandView`, so the lists need not pass it).
/// (A plain key rather than `@Entry`: that macro needs Xcode's SwiftUI plugin, and the app builds with the Command
/// Line Tools alone.)
private struct LinkedPullRequestsKey: EnvironmentKey {
    static let defaultValue: [String: [PullRequest]] = [:]
}

extension EnvironmentValues {
    var linkedPullRequests: [String: [PullRequest]] {
        get { self[LinkedPullRequestsKey.self] }
        set { self[LinkedPullRequestsKey.self] = newValue }
    }
}

/// The PR of a Jira task on its row: the PR icon and number (or how many), coloured by the worst state among them.
/// Clicking opens the PR (the first, with several); the tip lists each one with its state.
struct LinkedPRBadge: View {
    let prs: [PullRequest]
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        if let first = prs.first, let state = LinkedPullRequests.state(of: prs) {
            Button {
                NSWorkspace.shared.open(first.url)
            } label: {
                HStack(spacing: 2) {
                    Image(systemName: "arrow.triangle.pull")
                    Text(prs.count == 1 ? "#\(first.number)" : "\(prs.count) PRs").monospacedDigit()
                }
                .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                .foregroundStyle(color(state))
                .lineLimit(1)
                .fixedSize()
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .islandTip(prs.map { "#\($0.number) · \(LinkedPullRequests.State($0).label) · \($0.title)" }.joined(separator: "\n"))
        }
    }

    private func color(_ state: LinkedPullRequests.State) -> Color {
        switch state {
        case .ciFailed: Color(palette.red)
        case .changesRequested: Color(palette.amber)
        case .ciRunning: Color(palette.amber)
        case .waiting: Color(palette.textSecondary)
        case .approved: Color(palette.green)
        }
    }
}
