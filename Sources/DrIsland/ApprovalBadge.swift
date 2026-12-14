import SwiftUI
import DrIslandCore

/// The people who approved a PR out of those needed («1/2»: one, or two when the Jira task has `2nd_review`), green once
/// met. CodeRabbit's approval is not counted here: the row's first icon shows it (`PullRequestRow.checksIcon`).
struct ApprovalBadge: View {
    let tally: ApprovalTally
    let required: Int
    /// Who approved, for the tip (neither CodeRabbit nor the user).
    let approvers: [String]
    /// The room it takes at the start of a PR row («N/M»).
    static let width: CGFloat = 26
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        Text("\(min(tally.humans, 9))/\(required)")
                .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(tally.humans >= required ? Color(palette.green) : Color(palette.textSecondary))
                .islandTip(peopleTip)
    }

    private var peopleTip: String {
        let rule = required > ApprovalRule.defaultHumans ? " (2nd_review no Jira)" : ""
        let who = approvers.isEmpty ? "" : " · " + approvers.joined(separator: ", ")
        return "Aprovações: \(tally.humans) de \(required)\(rule)\(who)"
    }
}
