import AppKit
import DrIslandCore
import SwiftUI

/// One PR, all in one line: #number, CI and CodeRabbit, approvals, title, why it needs attention, its Jira task and its
/// owner. Clicking opens it (on the task, the task); the context menu copies the link or silences it.
struct PullRequestRow: View {
    let pr: PullRequest
    /// The unseen change on this PR, shown as a tag and a tinted row (nil with row alerts off).
    let change: PRChange?
    @AppStorage(SettingsKey.prMutes) private var mutesJSON = "[]"
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.linkedTasks) private var linkedTasks
    @Environment(\.listSealCount) private var sealCount

    var body: some View {
        Button {
            NSWorkspace.shared.open(pr.url)
        } label: {
            row
        }
        .buttonStyle(.plain)
        .islandTip(rowTip, reads: .nothing)
        .accessibilityLabel(pr.spoken(change: change, task: task))
        .opacity(PRMutes.isMuted(prID: pr.id, in: PRMutes.decode(mutesJSON)) ? 0.45 : 1)
        .contextMenu { menu }
    }

    private var row: some View {
        ListRow(
            key: "#\(pr.number)", title: task.map { LinkedTasks.title(pr.title, without: $0.key) } ?? pr.title, tint: tint,
            mark: palette.mark(for: emphasis).map(Color.init)
        ) {
            EmptyView()
        } afterKey: {
            checksIcon.frame(width: metrics.type(19))
            // One width on every row so the titles stay in line; empty on drafts.
            approvalSeals.frame(width: metrics.type(ApprovalSeals.width(sealCount)), alignment: .leading)
        } trailing: {
            changesRequestedIcon
            conflictsIcon
            if let state = rowState { Pill(state.text, state.color) }
            if pr.isDraft { Pill("draft", Color(palette.neutral)) }
            if let task { LinkedTaskBadge(link: task) }
            Avatar(name: pr.author, isMine: pr.isMine)
        }
    }

    /// The Jira task its title names; the row shows the key apart, so the title goes without it.
    private var task: LinkedTask? { linkedTasks.link(for: pr.title) }

    @ViewBuilder private var approvalSeals: some View {
        if let tally = pr.approvalTally, !pr.isDraft { ApprovalSeals(pr: pr, tally: tally) } else { Color.clear.frame(height: 1) }
    }

    /// Left out when the row's label already says it, as `conflictsIcon` is: the title gets the room.
    @ViewBuilder private var changesRequestedIcon: some View {
        if pr.review == .changesRequested, !["alterações", "alterações pedidas", "rejeitado"].contains(rowState?.text) {
            Image(systemName: "exclamationmark.bubble.fill").foregroundStyle(Color(palette.amber)).islandTip("Alterações pedidas")
        }
    }

    @ViewBuilder private var conflictsIcon: some View {
        if pr.hasConflicts, rowState?.text != "conflitos" {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color(palette.quietChrome ? palette.accent : palette.amber))
                .islandTip("Conflitos com a branch base")
        }
    }

    /// The unseen change or, without one, why the PR needs attention.
    private var rowState: (text: String, color: Color)? {
        if let change { return (change.label, change.tone.color(in: palette)) }
        return attentionReason.map { ($0.text, $0.tone.color(in: palette)) }
    }

    /// What the row does not show: the repository and, on the user's own PRs, the threads left to resolve, before the
    /// whole title; the author is the avatar's tip.
    private var rowTip: String {
        [pr.repositoryName, pr.openThreadsText].compactMap { $0 }.joined(separator: " · ") + "\n" + pr.title
    }

    /// The calm look's dot (see `RowEmphasis.pullRequest`).
    private var emphasis: RowEmphasis {
        RowEmphasis.pullRequest(
            flagged: pr.codeRabbitFlagged, ciFailing: pr.ci == .failing, change: change?.tone,
            reviewReason: pr.role == .reviewRequested ? attentionReason?.tone : nil)
    }

    /// CodeRabbit's open comments or rejection paint the row red (an unseen change still shows in its pill); otherwise an
    /// unseen change paints it, and so does a review that waits on the user for a reason other than "new".
    private var tint: Color? {
        if pr.codeRabbitFlagged { return Color(palette.red).opacity(0.16) }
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
            // Approved by everyone it needs: its group («Falta merge») already says so.
            if pr.review == .approved { return pr.teamReview == .approved ? nil : ("aprovaste", .info) }
        }
        if pr.ci == .failing { return ("CI falhou", .critical) }
        if pr.hasConflicts { return ("conflitos", .warning) }
        if pr.review == .changesRequested { return ("alterações pedidas", .warning) }
        return nil
    }

    /// CI and CodeRabbit in one icon (CodeRabbit's review is one of the checks): the rabbit in the CI's colour, filled
    /// once CodeRabbit approved and outlined until then; red and filled while CodeRabbit rejected it or has open comments.
    private var checksIcon: some View {
        let approved = pr.approvalTally?.codeRabbit == true
        return Image(systemName: approved || pr.codeRabbitFlagged ? "hare.fill" : "hare")
            .foregroundStyle(PullRequestChecks(pr).color(in: palette))
            .islandTip(pr.ciText + " · " + pr.codeRabbitText)
    }
}
