import DrIslandCore
import SwiftUI

/// A seal for each person who must approve a PR (one, or two when the Jira task has `2nd_review`): green once given,
/// dimmed while missing. CodeRabbit's approval is not counted here: the row's rabbit shows it (`PullRequestRow.checksIcon`).
struct ApprovalSeals: View {
    let pr: PullRequest
    let tally: ApprovalTally
    /// The room `count` seals take.
    static func width(_ count: Int) -> CGFloat { CGFloat(count) * 16 + CGFloat(max(count - 1, 0)) * 2 }
    @Environment(\.islandPalette) private var palette

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<pr.requiredHumanApprovals, id: \.self) { index in
                let given = index < tally.humans
                Image(systemName: given ? "checkmark.seal.fill" : "checkmark.seal")
                    .foregroundStyle(given ? Color(palette.green) : Color(palette.neutral).opacity(0.55))
            }
        }
        .islandTip(tip)
    }

    private var tip: String {
        let rule = pr.requiredHumanApprovals > ApprovalRule.defaultHumans ? " (2nd_review no Jira)" : ""
        let who = (pr.ownReview == .approved ? ["tu"] : []) + (pr.approvers ?? [])
        let names = who.isEmpty ? "" : " · " + who.joined(separator: ", ")
        return "Aprovações: \(tally.humans) de \(pr.requiredHumanApprovals)\(rule)\(names)"
    }
}

private struct ListSealCountKey: EnvironmentKey { static let defaultValue = ApprovalRule.defaultHumans }

extension EnvironmentValues {
    /// The most approvals a PR of the list needs: every row keeps room for as many seals, so the titles line up.
    var listSealCount: Int {
        get { self[ListSealCountKey.self] }
        set { self[ListSealCountKey.self] = newValue }
    }
}
