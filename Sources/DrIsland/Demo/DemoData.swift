import AppKit
import DrIslandCore

/// `DR_ISLAND_DEMO=1`: every store shows made-up (but believable) data instead of reading Claude, GitHub, Jira or the
/// music players, so the island can be photographed for the docs without exposing real work. Nothing is written to Jira
/// or GitHub, and the settings it needs are set in the volatile argument domain, so the user's preferences stay as they were.
enum DemoData {
    static let isOn = ProcessInfo.processInfo.environment["DR_ISLAND_DEMO"] != nil

    private static let site = "https://exemplo.atlassian.net/browse/"
    private static func issue(_ key: String) -> URL { URL(string: site + key)! }
    private static func pr(_ repo: String, _ number: Int) -> URL { URL(string: "https://github.com/exemplo/\(repo)/pull/\(number)")! }

    /// Settings the demo needs on (Jira, sprint, approvals), the Avisos block off as by default, plus a day of alerts, without touching the saved preferences.
    static func applySettings(now: Date = Date()) {
        var domain = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        domain[SettingsKey.jiraEnabled] = true
        domain[SettingsKey.showSprint] = true
        // The README images show the defaults, not this Mac's saved choice (the Avisos block is off by default).
        if domain[SettingsKey.showAlertsBlock] == nil { domain[SettingsKey.showAlertsBlock] = false }
        domain[SettingsKey.alertHistory] = AlertLog.encode(alerts(now: now))
        UserDefaults.standard.setVolatileDomain(domain, forName: UserDefaults.argumentDomain)
    }

    static func alerts(now: Date = Date()) -> [AlertEntry] {
        let minute = 60.0
        let items: [(Double, PRChange.Kind, String, String)] = [
            (4, .ciPassed, "#1482", "CI passou: #1482"),
            (18, .approved, "#1477", "Aprovado: #1477"),
            (41, .reviewRequested, "#1490", "Novo review: #1490"),
            (75, .jiraStatus, "APP-512", "Em revisão: APP-512"),
            (110, .newComment, "#1477", "Novo comentário: #1477"),
            (160, .jiraNew, "APP-538", "Nova task: APP-538"),
            (215, .ciFailed, "#1469", "CI falhou: #1469"),
            (260, .changesRequested, "#1469", "Alterações pedidas: #1469"),
            (330, .merged, "#1455", "Merged: #1455"),
            (1500, .jiraComment, "APP-497", "Novo comentário: APP-497"),
            (1700, .ciPassed, "#1455", "CI passou: #1455"),
        ]
        return items.map { AlertEntry(date: now - $0.0 * minute, kind: $0.1, prID: $0.2, ref: $0.2, message: $0.3) }
    }

    static var pullRequests: PullRequestSnapshot {
        let mine = [
            PullRequest(
                number: 1482, title: "APP-512 Simulador de crédito: novo passo de rendimentos", url: pr("app-web", 1482),
                repository: "exemplo/app-web",
                isDraft: false, ci: .passing, review: .reviewRequired, hasConflicts: false, role: .authored, commentCount: 3,
                approvalTally: ApprovalTally(humans: 1, codeRabbit: false, decision: .reviewRequired)),
            PullRequest(
                number: 1477, title: "APP-505 Exportar propostas para PDF", url: pr("app-web", 1477), repository: "exemplo/app-web",
                isDraft: false, ci: .passing, review: .approved, hasConflicts: false, role: .authored, commentCount: 6,
                approvalTally: ApprovalTally(humans: 1, codeRabbit: true, decision: .approved)),
            PullRequest(
                number: 1469, title: "APP-498 Corrigir arredondamento da TAEG", url: pr("api-core", 1469), repository: "exemplo/api-core",
                isDraft: false, ci: .failing, review: .changesRequested, hasConflicts: false, role: .authored, commentCount: 4,
                approvalTally: ApprovalTally(
                    humans: 0, codeRabbit: false, decision: .changesRequested, codeRabbitRejected: true, codeRabbitOpenThreads: 2)),
            PullRequest(
                number: 1491, title: "APP-520 Cache dos pedidos ao Banco de Portugal", url: pr("api-core", 1491),
                repository: "exemplo/api-core",
                isDraft: true, ci: .pending, review: .none, hasConflicts: false, role: .authored),
        ]
        let review = [
            PullRequest(
                number: 1490, title: "APP-531 Página de contactos com mapa", url: pr("app-web", 1490), repository: "exemplo/app-web",
                isDraft: false, ci: .passing, review: .reviewRequired, hasConflicts: false, role: .reviewRequested, commentCount: 1,
                author: "ana-costa", approvalTally: ApprovalTally(humans: 1, codeRabbit: true, decision: .reviewRequired),
                requiredHumanApprovals: 2),
            PullRequest(
                number: 1486, title: "APP-527 Migrar formulários para o novo design system", url: pr("app-web", 1486),
                repository: "exemplo/app-web",
                isDraft: false, ci: .pending, review: .reviewRequired, hasConflicts: true, role: .reviewRequested, commentCount: 8,
                author: "rui-martins", approvalTally: ApprovalTally(humans: 0, codeRabbit: false, decision: .reviewRequired)),
            PullRequest(
                number: 312, title: "Atualizar dependências do pipeline de deploy", url: pr("infra", 312), repository: "exemplo/infra",
                isDraft: false, ci: .passing, review: .reviewRequired, hasConflicts: false, role: .reviewRequested, author: "joana-reis",
                approvalTally: ApprovalTally(humans: 0, codeRabbit: true, decision: .reviewRequired)),
        ]
        return PullRequestSnapshot(authored: mine, reviewRequested: review)
    }

    static var unseen: [PRChange] {
        [PRChange(prID: pr("app-web", 1490).absoluteString, ref: "#1490", title: "Página de contactos com mapa", kind: .reviewRequested)]
    }

    static func sprint(now: Date = Date()) -> SprintInfo {
        SprintInfo(name: "SPRINT #24_Simuladores", start: now - 6 * 86_400, end: now + 8 * 86_400, id: 2401, boardID: 12)
    }

    private static func task(
        _ key: String, _ summary: String, _ status: String, _ category: JiraTask.Category, priority: String = "Média",
        type: String = "História", assignee: String? = "Eu", sprint: Bool = true, labels: [String] = [], approvers: [String]? = nil,
        flagged: Bool = false, comments: Int? = nil, points: Double? = nil
    ) -> JiraTask {
        JiraTask(
            key: key, summary: summary, status: status, category: category, priority: priority, url: issue(key), commentCount: comments,
            labels: labels, approvers: approvers, assignee: assignee, inActiveSprint: sprint, issueType: type, isFlagged: flagged,
            sprintIDs: sprint ? [2401] : [], storyPoints: points)
    }

    static var tasks: [JiraTask] {
        [
            task(
                "APP-512", "Simulador de crédito: novo passo de rendimentos", "Em revisão", .inProgress, priority: "Alta",
                labels: ["sprint-goal"], comments: 4, points: 5),
            task("APP-505", "Exportar propostas para PDF", "Em curso", .inProgress, comments: 2, points: 3),
            task(
                "APP-498", "Corrigir arredondamento da TAEG", "Em curso", .inProgress, priority: "Urgente", type: "Bug", flagged: true,
                points: 2),
            task("APP-520", "Cache dos pedidos ao Banco de Portugal", "Por fazer", .todo, type: "Tarefa", points: 0.5),
            task("APP-538", "Validar NIF no registo de clientes", "Por fazer", .todo, priority: "Baixa", points: 1),
        ]
    }

    static var approvals: [JiraTask] {
        [
            task(
                "APP-497", "Novo layout do comparador de seguros", "Em aprovação", .inProgress, assignee: "Ana Costa",
                labels: ["sprint-goal"], approvers: ["Eu", "Pedro Lima"], comments: 5),
            task(
                "APP-489", "Texto legal da página de consentimentos", "Em aprovação", .inProgress, assignee: "Joana Reis", approvers: ["Eu"]
            ),
        ]
    }

    static var backlog: [BacklogGroup] {
        let next = PlannedSprint(id: 2402, name: "SPRINT #25_Simuladores", start: Date() + 9 * 86_400)
        return [
            BacklogGroup(
                sprint: next,
                tasks: [
                    task(
                        "APP-541", "Simulador de crédito habitação: taxa mista", "Pronto para dev", .todo, assignee: "Rui Martins",
                        sprint: false),
                    task(
                        "APP-544", "Alertas por email quando a proposta expira", "Pronto para dev", .todo, assignee: "Ana Costa",
                        sprint: false),
                    task(
                        "APP-547", "Melhorar acessibilidade do formulário de contacto", "Por refinar", .todo, assignee: nil, sprint: false),
                ]),
            BacklogGroup(
                sprint: nil,
                tasks: [
                    task(
                        "APP-551", "Modo escuro no portal do cliente", "Por refinar", .todo, priority: "Baixa", assignee: nil, sprint: false
                    ),
                    task(
                        "APP-553", "Relatório mensal de conversões", "Por refinar", .todo, type: "Tarefa", assignee: "Pedro Lima",
                        sprint: false),
                ]),
        ]
    }

    static func usageHistory(now: Date = Date()) -> [DayUsage] {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.dateFormat = "yyyy-MM-dd"
        let peaks = [0.35, 0.62, 0.48, 0.91, 0.74, 0.22, 0.15, 0.55, 0.83, 0.67, 0.71, 0.58, 0.44, 0.42]
        return peaks.enumerated().map { index, peak in
            DayUsage(
                day: formatter.string(from: now - Double(peaks.count - 1 - index) * 86_400), sessionPeak: peak,
                weeklyPeak: min(0.12 * Double(index % 7 + 1), 1))
        }
    }

    static var cost: CostStore.Snapshot {
        func summary(_ opus: Double, _ sonnet: Double, tokens: Int) -> CostSummary {
            var result = CostSummary()
            result.byFamily[.opus] = CostSummary.Line(tokens: tokens * 2 / 3, cacheReadTokens: tokens * 8, cost: opus)
            result.byFamily[.sonnet] = CostSummary.Line(tokens: tokens / 3, cacheReadTokens: tokens * 3, cost: sonnet)
            result.total = CostSummary.Line(tokens: tokens, cacheReadTokens: tokens * 11, cost: opus + sonnet)
            return result
        }
        return CostStore.Snapshot(
            today: summary(18.40, 3.75, tokens: 1_240_000), week: summary(96.20, 21.10, tokens: 6_850_000),
            fortnight: summary(171.90, 40.35, tokens: 12_400_000))
    }

    static var nowPlaying: NowPlaying {
        NowPlaying(
            player: .spotify, title: "Lisboa ao Entardecer", artist: "Trio do Cais", isPlaying: true, artworkURL: nil,
            position: 83, duration: 214, sourceBundleID: MusicPlayer.spotify.bundleID)
    }

    /// A simple gradient cover, so the music card does not show the placeholder note.
    static var artwork: NSImage {
        NSImage(size: NSSize(width: 120, height: 120), flipped: false) { rect in
            NSGradient(colors: [
                NSColor(red: 0.98, green: 0.55, blue: 0.24, alpha: 1), NSColor(red: 0.55, green: 0.20, blue: 0.62, alpha: 1),
            ])?
            .draw(in: rect, angle: -45)
            NSColor.white.withAlphaComponent(0.85).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 42, dy: 42)).fill()
            return true
        }
    }
}
