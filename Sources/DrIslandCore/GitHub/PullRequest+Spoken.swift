import Foundation

/// A PR's row in words: the tips of its icons and what VoiceOver reads for the whole row.
extension PullRequest {
    /// The repository's name from the PR's URL (github.com/<owner>/<repo>/pull/<n>); the stored field can be the owner
    /// alone.
    public var repositoryName: String {
        let path = url.pathComponents
        return path.count > 2 ? path[2] : repository
    }

    public var ciText: String {
        switch ci {
        case .passing: "CI a passar"
        case .failing: "CI falhou"
        case .pending: "CI a correr"
        case .none: "Sem CI"
        }
    }

    /// CodeRabbit asked for changes or left comments still open (never on drafts, which it does not review for real).
    public var codeRabbitFlagged: Bool { !isDraft && approvalTally?.codeRabbitFlagged == true }

    public var codeRabbitText: String {
        guard let tally = approvalTally, codeRabbitFlagged else {
            return approvalTally?.codeRabbit == true ? "CodeRabbit aprovou" : "CodeRabbit ainda não aprovou"
        }
        let threads = tally.codeRabbitOpenThreads
        let open = threads == 0 ? nil : "\(threads) comentário\(threads == 1 ? "" : "s") do CodeRabbit por resolver"
        return [tally.codeRabbitRejected ? "CodeRabbit pediu alterações" : nil, open].compactMap { $0 }.joined(separator: " · ")
    }

    /// The user's own approval on a review request is not the PR's: it is only "approved" once the approval bar is met.
    public var isOnlyApprovedByUser: Bool { role == .reviewRequested && review == .approved && teamReview != .approved }

    public var reviewText: String? {
        if isOnlyApprovedByUser { return "Aprovaste; faltam aprovações" }
        switch review {
        case .approved: return "Aprovado"
        case .changesRequested: return "Alterações pedidas"
        case .reviewRequired: return "Aguarda review"
        case .none: return nil
        }
    }

    /// «2 threads por resolver», on the user's own PRs.
    public var openThreadsText: String? {
        guard role == .authored, let threads = unresolvedThreadCount, threads > 0 else { return nil }
        return "\(threads) thread\(threads == 1 ? "" : "s") por resolver"
    }

    /// The whole row for VoiceOver: the unseen change first, then which PR it is, then its state.
    public func spoken(change: PRChange?, task: LinkedTask? = nil) -> String {
        var parts: [String?] = [change?.label, "PR \(number)", title, repositoryName]
        if !isMine, let author { parts.append("de \(author)") }
        parts.append(task?.spoken)
        if isDraft { parts.append("rascunho") }
        parts.append(ciText)
        if !isDraft { parts.append(codeRabbitText) }
        parts.append(reviewText)
        if !isDraft, let approvalTally { parts.append("aprovações: \(approvalTally.humans) de \(requiredHumanApprovals)") }
        if hasConflicts { parts.append("conflitos com a branch base") }
        parts.append(openThreadsText)
        return parts.compactMap { $0 }.joined(separator: ", ")
    }
}
