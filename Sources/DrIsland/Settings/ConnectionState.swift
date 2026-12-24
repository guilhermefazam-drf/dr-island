import DrIslandCore
import Foundation

/// How a source is doing, in words for its settings page.
enum ConnectionState: Equatable {
    case checking
    case ok(String)
    case paused(String)
    /// What is wrong and how to fix it, with the terminal command when there is one.
    case problem(String, command: String? = nil)

    private static func read(_ date: Date?) -> String {
        date.map { "Ligado · lido às \($0.formatted(date: .omitted, time: .shortened))" } ?? "Ligado"
    }

    @MainActor init(claude store: UsageStore) {
        self =
            switch store.status {
            case .loading: .checking
            case .ok: .ok(Self.read(store.freshness.readAt))
            case .noCredentials: .problem("Sem sessão: faz login no Claude Code")
            case .unauthorized: .problem("Sessão expirada: abre o Claude Code para a renovar")
            case .offline: .problem("Sem ligação à Anthropic")
            case .rateLimited: .paused("A Anthropic está a limitar os pedidos; volta a tentar sozinho")
            }
    }

    @MainActor init(github store: PullRequestStore) {
        self =
            switch store.status {
            case .disabled, .loading: .checking
            case .ok: .ok(Self.read(store.readAt))
            case .notInstalled: .problem("O gh não está instalado, ou está noutro sítio (ver Avançado)", command: "brew install gh")
            case .notAuthenticated: .problem("O gh não tem sessão iniciada", command: "gh auth login")
            case .error(let message): .problem(message)
            }
    }

    @MainActor init(jira store: JiraStore) {
        self =
            switch store.status {
            case .disabled, .loading: Settings.jiraNeeded ? .checking : .paused("Em pausa: nada na ilha usa o Jira")
            case .ok: Settings.jiraNeeded ? .ok(Self.read(store.readAt)) : .paused("Em pausa: nada na ilha usa o Jira")
            case .notConfigured: .problem("Preenche o site, o email e o token")
            case .unauthorized: .problem("Email ou token inválidos")
            case .invalidSite: .problem("Site inválido (ex.: empresa.atlassian.net)")
            case .offline: .problem("Sem ligação ao Jira")
            case .rateLimited: .paused("O Jira está a limitar os pedidos; volta a tentar sozinho")
            case .error(let code): .problem("O Jira respondeu com o erro \(code)")
            }
    }
}
