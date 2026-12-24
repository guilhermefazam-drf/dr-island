import DrIslandCore
import SwiftUI

/// «Jira» › «Ligação»: the account, the API token (only ever in the Keychain) and whether it works.
struct JiraAccountRows: View {
    let store: JiraStore
    @AppStorage(SettingsKey.jiraSite) private var site = ""
    @AppStorage(SettingsKey.jiraEmail) private var email = ""
    @State private var tokenInput = ""
    @State private var hasToken = SecretStore.exists(account: Settings.jiraTokenAccount)
    @State private var tokenMessage: String?
    @State private var testing = false
    @State private var testResult: String?

    var body: some View {
        ConnectionRow(state: ConnectionState(jira: store))
        TextField("Site", text: $site, prompt: Text("empresa.atlassian.net"))
        TextField("Email", text: $email, prompt: Text("nome@empresa.pt"))
        LabeledContent {
            HStack {
                SecureField("API token", text: $tokenInput, prompt: Text(hasToken ? "guardado no Keychain" : "cola o token aqui"))
                    .labelsHidden().onSubmit(saveToken)
                Button("Guardar", action: saveToken).disabled(tokenInput.isEmpty)
                if hasToken { Button("Remover", role: .destructive, action: removeToken) }
            }
        } label: {
            Text("API token")
            Link("Criar um na Atlassian", destination: URL(string: "https://id.atlassian.com/manage-profile/security/api-tokens")!)
                .font(.caption)
        }
        if let tokenMessage { Text(tokenMessage).font(.caption).foregroundStyle(.secondary) }
        TestRow(title: "Testar ligação", running: testing, result: testResult) { Task { await test() } }
    }

    private func saveToken() {
        let value = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        do {
            try SecretStore.write(value, account: Settings.jiraTokenAccount)
            tokenInput = ""
            hasToken = true
            tokenMessage = "Token guardado no Keychain."
            NotificationCenter.default.post(name: .jiraTokenChanged, object: nil)
        } catch {
            tokenMessage = "Não foi possível guardar no Keychain: \(error)"
        }
    }

    private func removeToken() {
        SecretStore.delete(account: Settings.jiraTokenAccount)
        hasToken = false
        tokenMessage = "Token removido."
        NotificationCenter.default.post(name: .jiraTokenChanged, object: nil)
    }

    private func test() async {
        testing = true
        defer { testing = false }
        // Prefer what is typed in the field so the user can test before saving.
        let typed = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let stored = typed.isEmpty ? await Task.detached { SecretStore.read(account: Settings.jiraTokenAccount) ?? "" }.value : typed
        let config = Settings.jiraConfig(token: stored)
        do {
            let name = try await JiraClient().myself(config)
            testResult = "OK — ligado como \(name)"
        } catch JiraError.notConfigured {
            testResult = "Preenche o site, o email e o token."
        } catch JiraError.invalidSite {
            testResult = "URL inválido (tem de ser https, ex.: empresa.atlassian.net)."
        } catch JiraError.unauthorized {
            testResult = "Email ou token inválidos."
        } catch JiraError.network {
            testResult = "Sem ligação ao Jira."
        } catch {
            testResult = "Falhou: \(error)"
        }
    }
}
