import AppKit
import DrIslandCore
import SwiftUI

/// One PR: CI, review state, #number, title, then why it needs attention and who owns it.
/// Clicking opens it; the context menu copies the link or silences it.
struct PullRequestRow: View {
    let pr: PullRequest
    /// The unseen change on this PR, shown as a tag and a tinted row (nil with row alerts off).
    let change: PRChange?
    @AppStorage(SettingsKey.prMutes) private var mutesJSON = "[]"
    @Environment(\.islandPalette) private var palette

    var body: some View {
        Button {
            NSWorkspace.shared.open(pr.url)
        } label: {
            ListRow(key: "#\(pr.number)", title: pr.title, tint: tint, mark: palette.mark(for: emphasis).map(Color.init)) {
                checksIcon.frame(width: 19)
                ReviewIcon(pr: pr).frame(width: 18)
                // Beside the review state, one width on every row so the keys stay in line; empty on drafts.
                Group {
                    if let tally = pr.approvalTally, !pr.isDraft {
                        ApprovalBadge(tally: tally, required: pr.requiredHumanApprovals, approvers: pr.approvers ?? [])
                    } else {
                        Color.clear
                    }
                }
                .frame(width: ApprovalBadge.width, alignment: .leading)
            } trailing: {
                // At the right end, so a conflict does not push this row's key and title out of line with the others.
                if pr.hasConflicts {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(
                        Color(palette.quietChrome ? palette.accent : palette.amber)
                    ).islandTip(
                        "Conflitos com a branch base")
                }
                if let change {
                    Pill(change.label, change.tone.color(in: palette))
                } else if let reason = attentionReason {
                    Pill(reason.text, reason.tone.color(in: palette))
                }
                if pr.isDraft { Pill("draft", Color(palette.neutral)) }
                Avatar(name: pr.author, isMine: pr.isMine)
            }
        }
        .buttonStyle(.plain)
        .islandTip(rowTip)
        .opacity(PRMutes.isMuted(prID: pr.id, in: PRMutes.decode(mutesJSON)) ? 0.45 : 1)
        .contextMenu { menu }
    }

    /// The repository's name from the PR's URL (github.com/<owner>/<repo>/pull/<n>); the stored field can be the owner
    /// alone.
    private var repositoryName: String {
        let path = pr.url.pathComponents
        return path.count > 2 ? path[2] : pr.repository
    }

    /// The row has no details line: the repository and, on the user's own PRs, the threads left to resolve are in its
    /// tip, before the title; the author is the avatar's tip.
    private var rowTip: String {
        var parts = [repositoryName]
        if pr.role == .authored, let comments = pr.unresolvedThreadCount, comments > 0 {
            parts.append("\(comments) thread\(comments == 1 ? "" : "s") por resolver")
        }
        return parts.joined(separator: " · ") + "\n" + pr.title
    }

    /// The calm look's dot (see `RowEmphasis.pullRequest`).
    private var emphasis: RowEmphasis {
        RowEmphasis.pullRequest(
            flagged: rabbitFlagged, ciFailing: pr.ci == .failing, change: change?.tone,
            reviewReason: pr.role == .reviewRequested ? attentionReason?.tone : nil)
    }

    /// CodeRabbit's open comments or rejection paint the row red (an unseen change still shows in its pill); otherwise an
    /// unseen change paints it, and so does a review that waits on the user for a reason other than "new".
    private var tint: Color? {
        if rabbitFlagged { return Color(palette.red).opacity(0.16) }
        if let change { return change.tone.color(in: palette).opacity(0.16) }
        if pr.role == .reviewRequested, let reason = attentionReason, reason.tone != .info {
            return reason.tone.color(in: palette).opacity(0.12)
        }
        return nil
    }

    @ViewBuilder private var menu: some View {
        Button("Abrir no navegador") { NSWorkspace.shared.open(pr.url) }
        Button("Copiar link", action: copyLink)
        if pr.ci == .failing {
            Button("Abrir o CI com falha") { NSWorkspace.shared.open(pr.url.appendingPathComponent("checks")) }
        }
        Divider()
        if PRMutes.isMuted(prID: pr.id, in: PRMutes.decode(mutesJSON)) {
            Button("Reativar avisos", action: unmute)
        } else {
            Menu("Silenciar este PR") {
                Button("1 hora") { mute(.pr(pr, until: Date().addingTimeInterval(3600))) }
                Button("1 dia") { mute(.pr(pr, until: Date().addingTimeInterval(86400))) }
                Button("Até eu reativar") { mute(.pr(pr, until: nil)) }
            }
            Menu("Silenciar o repositório") {
                Button("1 dia") { mute(.repository(pr, until: Date().addingTimeInterval(86400))) }
                Button("Até eu reativar") { mute(.repository(pr, until: nil)) }
            }
        }
    }

    private func copyLink() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(pr.url.absoluteString, forType: .string)
    }

    private func mute(_ mute: PRMute) { mutesJSON = PRMutes.encode(PRMutes.adding(mute, to: PRMutes.decode(mutesJSON))) }

    private func unmute() {
        let mutes = PRMutes.decode(mutesJSON)
        mutesJSON = PRMutes.encode(PRMutes.removing(key: "repo:" + pr.repository, from: PRMutes.removing(key: "pr:" + pr.id, from: mutes)))
    }

    /// Why a PR needs attention right now, so the row says it in words and not only with an icon. In the review block
    /// this is only a label: it never feeds the attention dot or the alerts.
    private var attentionReason: (text: String, tone: PRChange.Tone)? {
        if pr.role == .reviewRequested {
            // The verdict the user gave stays on the row until the PR is merged or closed.
            if pr.review == .changesRequested { return ("rejeitado", .critical) }
            if pr.review == .approved { return pr.teamReview == .approved ? ("falta merge", .success) : ("aprovaste", .info) }
        }
        if pr.ci == .failing { return ("CI falhou", .critical) }
        if pr.hasConflicts { return ("conflitos", .warning) }
        if pr.review == .changesRequested { return ("alterações pedidas", .warning) }
        // Approved under the team's bar and nothing in the way: only the merge is left.
        if pr.teamReview == .approved, !pr.isDraft { return ("falta merge", .success) }
        return nil
    }

    /// CodeRabbit asked for changes or left comments still open (never on drafts, which it does not review for real).
    private var rabbitFlagged: Bool { !pr.isDraft && pr.approvalTally?.codeRabbitFlagged == true }

    /// CI and CodeRabbit in one icon (CodeRabbit's review is one of the checks): the rabbit in the CI's colour, filled
    /// once CodeRabbit approved and outlined until then; red and filled while CodeRabbit rejected it or has open comments.
    private var checksIcon: some View {
        let approved = pr.approvalTally?.codeRabbit == true
        return Image(systemName: approved || rabbitFlagged ? "hare.fill" : "hare")
            .foregroundStyle(rabbitFlagged ? Color(palette.red) : Self.ciColor(pr.ci, palette))
            .islandTip(Self.ciText(pr.ci) + " · " + rabbitText(approved: approved))
    }

    private func rabbitText(approved: Bool) -> String {
        guard let tally = pr.approvalTally, rabbitFlagged else { return approved ? "CodeRabbit aprovou" : "CodeRabbit ainda não aprovou" }
        let threads = tally.codeRabbitOpenThreads
        let open = threads == 0 ? nil : "\(threads) comentário\(threads == 1 ? "" : "s") do CodeRabbit por resolver"
        return [tally.codeRabbitRejected ? "CodeRabbit pediu alterações" : nil, open].compactMap { $0 }.joined(separator: " · ")
    }

    private static func ciText(_ ci: CIState) -> String {
        switch ci {
        case .passing: return "CI a passar"
        case .failing: return "CI falhou"
        case .pending: return "CI a correr"
        case .none: return "Sem CI"
        }
    }

    /// In the calm look only a failing CI has a colour; passing and running are grey.
    private static func ciColor(_ ci: CIState, _ palette: IslandPalette) -> Color {
        if palette.quietChrome, ci != .failing { return Color(palette.textTertiary) }
        switch ci {
        case .passing: return Color(palette.green)
        case .failing: return Color(palette.red)
        case .pending: return Color(palette.amber)
        case .none: return Color(palette.neutral)
        }
    }
}
