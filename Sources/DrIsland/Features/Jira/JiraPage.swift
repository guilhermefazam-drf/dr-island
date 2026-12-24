import DrIslandCore
import SwiftUI

struct JiraPage: View {
    @AppStorage(SettingsKey.jiraEnabled) private var enabled = false
    @AppStorage(SettingsKey.jiraSite) private var site = ""
    @AppStorage(SettingsKey.jiraEmail) private var email = ""
    @AppStorage(SettingsKey.jiraJQL) private var jql = JiraConfig.defaultJQL
    @AppStorage(SettingsKey.jiraApproverEnabled) private var approverEnabled = true
    @AppStorage(SettingsKey.jiraApproverJQL) private var approverJQL = JiraConfig.defaultApproverJQL
    @AppStorage(SettingsKey.jiraMaxTasks) private var maxTasks = ListLimit.standard
    @AppStorage(SettingsKey.jiraRowTemplate) private var rowTemplate = JiraRowTemplate.complete.rawValue
    @AppStorage(SettingsKey.jiraRowCustom) private var rowCustom = JiraRowTemplate.complete.options?.encoded ?? ""
    @AppStorage(SettingsKey.jiraSort) private var sortRaw = JiraTaskSort.priority.rawValue
    @AppStorage(SettingsKey.jiraSprintGoalFirst) private var sprintGoalFirst = true
    @AppStorage(SettingsKey.showSprint) private var showSprint = true
    @AppStorage(SettingsKey.showManagement) private var showManagement = true
    @AppStorage(SettingsKey.jiraSprintBoards) private var sprintBoards = ""
    @State private var boards: [JiraBoard] = []
    @State private var boardsMessage: String?
    @State private var loadingBoards = false
    @AppStorage(SettingsKey.jiraRefreshSeconds) private var refresh = 180.0
    @AppStorage(SettingsKey.jiraBacklogEnabled) private var backlogEnabled = true
    @AppStorage(SettingsKey.jiraBacklogProject) private var backlogProject = ""
    @AppStorage(SettingsKey.jiraBacklogJQL) private var backlogJQL = ""
    @State private var tokenInput = ""
    @State private var hasToken = SecretStore.exists(account: Settings.jiraTokenAccount)
    @State private var tokenMessage: String?
    @State private var testing = false
    @State private var testResult: String?

    var body: some View {
        Form {
            Section {
                ToggleRow("Mostrar tasks do Jira", isOn: $enabled)
            }
            Section("Conta") {
                TextField("Site", text: $site, prompt: Text("empresa.atlassian.net"))
                TextField("Email", text: $email, prompt: Text("nome@empresa.pt"))
                LabeledContent("API token") {
                    HStack {
                        SecureField("", text: $tokenInput, prompt: Text(hasToken ? "guardado no Keychain" : "cola o token aqui"))
                            .onSubmit(saveToken)
                        Button("Guardar", action: saveToken).disabled(tokenInput.isEmpty)
                        if hasToken { Button("Remover", role: .destructive, action: removeToken) }
                    }
                }
                if let tokenMessage { Text(tokenMessage).font(.caption).foregroundStyle(.secondary) }
                Link(
                    "Criar um API token na Atlassian",
                    destination: URL(string: "https://id.atlassian.com/manage-profile/security/api-tokens")!
                )
                .font(.caption)
                TestRow(title: "Testar ligação", running: testing, result: testResult) { Task { await test() } }
            }
            .disabled(!enabled)
            Section("Sprint") {
                ToggleRow(
                    "Mostrar a sprint",
                    detail:
                        "Um card com as sprints ativas: nome, barra de tempo e as tuas tasks até ao fim. Com várias streams, uma secção por sprint.",
                    isOn: $showSprint)
                ForEach(boards) { board in
                    Toggle(
                        board.name,
                        isOn: Binding(
                            get: { BoardParser.parseIDs(sprintBoards).contains(board.id) },
                            set: { on in
                                var ids = BoardParser.parseIDs(sprintBoards)
                                if on { ids.insert(board.id) } else { ids.remove(board.id) }
                                sprintBoards = BoardParser.format(ids)
                            }))
                }
                HStack(spacing: 10) {
                    Button(boards.isEmpty ? "Escolher streams (boards)" : "Atualizar a lista de streams") { Task { await loadBoards() } }
                        .disabled(loadingBoards)
                    if loadingBoards { ProgressView().controlSize(.small) }
                }
                Text(boardsMessage ?? defaultBoardsHint).font(.caption).foregroundStyle(.secondary)
            }
            .disabled(!enabled)
            Section("Gestão") {
                ToggleRow(
                    "Mostrar a página «Gestão»",
                    detail:
                        "A segunda página da ilha, com os gráficos de manager. Passa-se a ela pelo botão de gráficos no topo da ilha, com um deslize horizontal de dois dedos, pelos pontinhos no fundo ou pelo botão do card da sprint. Desligada, a ilha fica só com o resumo, e o botão de gráficos volta a ligá-la.",
                    isOn: $showManagement)
            }
            .disabled(!enabled)
            Section("Tasks") {
                TextField("JQL", text: $jql, axis: .vertical).lineLimit(2...4)
                ListLimitRow(
                    title: "Máximo de tasks por lista",
                    detail:
                        "De 1 a 50, pela ordem do JQL, nas tuas tasks (contando as da sprint) e nas aprovações. Só há avisos das tasks lidas; aplica-se na próxima leitura.",
                    limit: $maxTasks)
                SliderRow(title: "Atualizar a cada", value: "\(Int(refresh)) s", number: $refresh, range: 60...900, step: 30)
            }
            .disabled(!enabled)
            Section {
                Picker("Modelo", selection: Binding(get: { JiraRowTemplate(stored: rowTemplate) }, set: { rowTemplate = $0.rawValue })) {
                    ForEach(JiraRowTemplate.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                ForEach(JiraRowOptions.Element.allCases, id: \.self) { element in
                    ToggleRow(element.title, isOn: rowBinding(element))
                }
            } header: {
                Text("Linhas dos cards Jira e Sprint")
            } footer: {
                Text(
                    "«Simples» mostra o ícone, a chave, o estado e o responsável; «Completo» junta a prioridade, os story points e o PR ligado. Para esconder só os story points, desliga o interruptor deles. Mudar um interruptor passa a «Personalizado». Vale para os cards Jira e Sprint; o Backlog não muda."
                )
            }
            .disabled(!enabled)
            Section {
                Picker("Ordenar tasks por", selection: Binding(get: { JiraTaskSort(stored: sortRaw) }, set: { sortRaw = $0.rawValue })) {
                    ForEach(JiraTaskSort.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                ToggleRow(
                    "Sprint Goal sempre primeiro",
                    detail:
                        "As tasks com a label Sprint_Goal ficam acima das outras. Desligado, seguem a ordem escolhida como as restantes.",
                    isOn: $sprintGoalFirst)
            } header: {
                Text("Ordenação dos cards Jira e Sprint")
            } footer: {
                Text(sortFooter)
            }
            .disabled(!enabled)
            Section("Aprovações") {
                ToggleRow(
                    "Mostrar tasks em que sou approver", detail: "Uma secção no card Jira, com as tasks que esperam a tua aprovação.",
                    isOn: $approverEnabled)
                TextField("JQL", text: $approverJQL, axis: .vertical).lineLimit(2...4)
            }
            .disabled(!enabled)
            Section("Backlog") {
                ToggleRow(
                    "Mostrar o backlog da equipa",
                    detail:
                        "Um card próprio, como a vista Backlog do Jira: uma lista por cada sprint futura e, no fim, as tasks sem sprint. Lê até 100 tasks.",
                    isOn: $backlogEnabled)
                TextField("Projeto", text: $backlogProject, prompt: Text("vazio = o das tuas tasks (ex.: TEP)"))
                TextField("JQL", text: $backlogJQL, prompt: Text("vazio = backlog do projeto"), axis: .vertical).lineLimit(2...4)
            }
            .disabled(!enabled)
        }
        .formStyle(.grouped)
    }

    private var sortFooter: String {
        let detail =
            switch JiraTaskSort(stored: sortRaw) {
            case .priority: "Da prioridade mais alta para a mais baixa; em empate, a última atualizada primeiro."
            case .board: "A ordem em que a equipa arrumou as tasks no board do Jira (o rank); as que não têm rank ficam no fim."
            case .status:
                "Em curso primeiro, depois por fazer e por fim as que esperam por outros (review, teste, aprovação); em empate, pela prioridade."
            case .updated: "A última alterada primeiro."
            }
        return detail + " As bloqueadas continuam numa lista própria, ordenada da mesma forma. O Backlog não muda."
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

    private var defaultBoardsHint: String {
        sprintBoards.isEmpty
            ? "Sem nenhuma escolhida, mostra as sprints ativas das streams onde tens (ou tiveste) tasks."
            : "A mostrar as sprints ativas de \(BoardParser.parseIDs(sprintBoards).count) stream(s)."
    }

    private func loadBoards() async {
        loadingBoards = true
        defer { loadingBoards = false }
        let token = await Task.detached { SecretStore.read(account: Settings.jiraTokenAccount) ?? "" }.value
        do {
            boards = try await JiraClient().fetchBoards(Settings.jiraConfig(token: token))
            boardsMessage = boards.isEmpty ? "Nenhum board scrum encontrado." : nil
        } catch {
            boardsMessage = "Não foi possível ler os boards: \(error)"
        }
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

    /// One element's switch: shows the template's value; flipping it keeps the rest and picks the template that now
    /// matches («Personalizado» when none does).
    private func rowBinding(_ element: JiraRowOptions.Element) -> Binding<Bool> {
        Binding {
            Settings.jiraRowOptions(template: rowTemplate, custom: rowCustom).shows(element)
        } set: { on in
            var options = Settings.jiraRowOptions(template: rowTemplate, custom: rowCustom)
            if on { options.shown.insert(element) } else { options.shown.remove(element) }
            rowCustom = options.encoded
            rowTemplate = JiraRowTemplate.matching(options).rawValue
        }
    }
}
