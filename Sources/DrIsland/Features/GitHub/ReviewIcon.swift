import DrIslandCore
import SwiftUI

/// A PR's review state as an icon with its tooltip.
struct ReviewIcon: View {
    let pr: PullRequest
    @Environment(\.islandPalette) private var palette

    var body: some View {
        if let text = pr.reviewText { icon.islandTip(text) }
    }

    @ViewBuilder private var icon: some View {
        if pr.isOnlyApprovedByUser {
            Image(systemName: "checkmark.circle").foregroundStyle(Color(palette.neutral))
        } else {
            switch pr.review {
            case .approved: Image(systemName: "checkmark.seal.fill").foregroundStyle(Color(palette.green))
            case .changesRequested: Image(systemName: "exclamationmark.bubble.fill").foregroundStyle(Color(palette.amber))
            case .reviewRequired: Image(systemName: "eye").foregroundStyle(Color(palette.neutral))
            case .none: EmptyView()
            }
        }
    }
}
