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

/// The PR of a Jira task on its row: the PR icon and number (or how many), in the colour of its rabbit in the PR
/// card (`PullRequestChecks`; the worst among several).
/// Clicking opens the PR (the first, with several); the tip lists each one with its state.
struct LinkedPRBadge: View {
    let prs: [PullRequest]
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        if let first = prs.first, let checks = PullRequestChecks.worst(of: prs) {
            Button {
                NSWorkspace.shared.open(first.url)
            } label: {
                HStack(spacing: 2) {
                    Image(systemName: "arrow.triangle.pull")
                    Text(prs.count == 1 ? "#\(first.number)" : "\(prs.count) PRs").monospacedDigit()
                }
                .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                .foregroundStyle(checks.color(in: palette))
                .lineLimit(1)
                .fixedSize()
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .islandTip(tip)
        }
    }

    /// Why it has that colour, then where the review stands.
    private var tip: String {
        prs.map { pr in
            let state = [pr.ciText, pr.isDraft ? nil : pr.codeRabbitText, LinkedPullRequests.State(pr).reviewLabel]
            return "#\(pr.number) · \(pr.title)\n" + state.compactMap { $0 }.joined(separator: " · ")
        }.joined(separator: "\n")
    }
}
