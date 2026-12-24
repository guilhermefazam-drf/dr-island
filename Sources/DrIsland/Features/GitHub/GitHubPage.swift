import DrIslandCore
import SwiftUI

struct GitHubPage: View {
    let store: PullRequestStore
    @AppStorage(SettingsKey.githubEnabled) private var enabled = true
    @AppStorage(SettingsKey.githubGhPath) private var ghPath = ""
    @AppStorage(SettingsKey.githubIncludeReviewRequests) private var includeReviews = true
    @AppStorage(SettingsKey.githubScope) private var scope = ""
    @AppStorage(SettingsKey.githubRefreshSeconds) private var refresh = 120.0
    @AppStorage(SettingsKey.githubLimit) private var limit = ListLimit.standard
    @State private var testing = false
    @State private var testResult: String?

    var body: some View {
        Form {
            Section("Ligação") {
                ToggleRow("Ligar ao GitHub", detail: "Só para ler, com a conta que já usas no gh.", isOn: $enabled)
                if enabled {
                    ConnectionRow(state: ConnectionState(github: store))
                    TestRow(title: "Testar ligação", running: testing, result: testResult) { Task { await test() } }
                }
            }
            if enabled {
                Section("O que mostrar") {
                    CardOffRow(.pullRequests)
                    ToggleRow("PRs a rever", detail: "Os que esperam o teu review, ao lado dos teus.", isOn: $includeReviews)
                    TextField(text: $scope, prompt: Text("todos")) {
                        Text("Só estes repositórios")
                        Text("org ou org/repo, separados por vírgulas.")
                    }
                    ListLimitRow(
                        title: "Máximo de PRs por lista", detail: "Os mais recentes. Os que ficam de fora também não avisam.", limit: $limit
                    )
                }
                AdvancedSection(summary: "Intervalo de leitura e caminho do gh") {
                    SliderRow(title: "Ler a cada", value: "\(Int(refresh)) s", number: $refresh, range: 60...600, step: 30)
                    TextField(text: $ghPath, prompt: Text(GitHubClient.locateGh() ?? "não encontrado")) {
                        Text("Caminho do gh")
                        Text("Vazio = a app procura-o.")
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func test() async {
        testing = true
        defer { testing = false }
        do {
            let snap = try await GitHubClient().fetch(Settings.githubOptions)
            testResult = "OK — \(snap.authored.count) teus, \(snap.reviewRequested.count) a rever"
        } catch GitHubError.notInstalled {
            testResult = "gh não encontrado. Instala com: brew install gh"
        } catch GitHubError.notAuthenticated {
            testResult = "Sem sessão. Corre no terminal: gh auth login"
        } catch GitHubError.failed(let message) {
            testResult = "Falhou: \(message)"
        } catch {
            testResult = "Falhou: \(error)"
        }
    }
}
