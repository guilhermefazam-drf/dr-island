import DrIslandCore
import SwiftUI

struct JiraPage: View {
    let store: JiraStore
    @AppStorage(SettingsKey.jiraEnabled) private var enabled = false
    @AppStorage(SettingsKey.jiraApproverEnabled) private var approverEnabled = true
    @AppStorage(SettingsKey.jiraMaxTasks) private var maxTasks = ListLimit.standard
    @AppStorage(SettingsKey.jiraRowTemplate) private var rowTemplate = JiraRowTemplate.complete.rawValue
    @AppStorage(SettingsKey.jiraRowCustom) private var rowCustom = JiraRowTemplate.complete.options?.encoded ?? ""
    @AppStorage(SettingsKey.jiraSort) private var sortRaw = JiraTaskSort.priority.rawValue
    @AppStorage(SettingsKey.jiraSprintGoalFirst) private var sprintGoalFirst = true
    @AppStorage(SettingsKey.jiraJQL) private var jql = JiraConfig.defaultJQL
    @AppStorage(SettingsKey.jiraApproverJQL) private var approverJQL = JiraConfig.defaultApproverJQL
    @AppStorage(SettingsKey.jiraRefreshSeconds) private var refresh = 180.0
    @AppStorage(SettingsKey.jiraBacklogProject) private var backlogProject = ""
    @AppStorage(SettingsKey.jiraBacklogJQL) private var backlogJQL = ""
    /// «Personalizado» was picked while its elements still matched another template: keep showing the switches.
    @State private var choosingElements = false

    private var template: JiraRowTemplate { JiraRowTemplate(stored: rowTemplate) }

    var body: some View {
        Form {
            Section {
                ToggleRow("Ligar ao Jira", detail: "Só para ler: a app nunca altera nada no Jira.", isOn: $enabled)
                if enabled { JiraAccountRows(store: store) }
            } header: {
                Text("Ligação")
            }
            if enabled {
                Section("O que mostrar") {
                    CardOffRow(.jira)
                    CardOffRow(.sprint)
                    CardOffRow(.backlog)
                    ToggleRow("Aprovações", detail: "As tasks que esperam a tua aprovação.", isOn: $approverEnabled)
                    ListLimitRow(
                        title: "Máximo de tasks por lista", detail: "As que ficam de fora também não avisam.", limit: $maxTasks)
                }
                JiraStreamsSection()
                rowsSection
                advanced
            }
        }
        .formStyle(.grouped)
    }

    private var rowsSection: some View {
        Section {
            Picker(selection: Binding(get: { JiraTaskSort(stored: sortRaw) }, set: { sortRaw = $0.rawValue })) {
                ForEach(JiraTaskSort.allCases, id: \.self) { Text($0.title).tag($0) }
            } label: {
                Text("Ordenar por")
                Text(sortDetail)
            }
            ToggleRow("Sprint Goal sempre primeiro", detail: "As tasks com a label Sprint_Goal.", isOn: $sprintGoalFirst)
            Picker(selection: templateBinding) {
                ForEach(JiraRowTemplate.allCases, id: \.self) { Text($0.title).tag($0) }
            } label: {
                Text("Cada linha mostra")
                Text(templateDetail)
            }
            .pickerStyle(.segmented)
            if choosingElements || template == .custom {
                ForEach(JiraRowOptions.Element.allCases, id: \.self) { element in
                    ToggleRow(element.title, isOn: rowBinding(element))
                }
            }
        } header: {
            Text("Linhas das tasks")
        } footer: {
            SectionNote("Nos cards Jira e Sprint. O Backlog segue a ordem do Jira.")
        }
    }

    private var advanced: some View {
        AdvancedSection(summary: "Intervalo de leitura, projeto do backlog e pesquisas JQL") {
            SliderRow(title: "Ler a cada", value: "\(Int(refresh)) s", number: $refresh, range: 60...900, step: 30)
            TextField(text: $backlogProject, prompt: Text("automático")) {
                Text("Projeto do backlog")
                Text("A chave, por exemplo TEP. Vazio = o das tuas tasks.")
            }
            query("JQL das tuas tasks", text: $jql, prompt: "a de origem")
            query("JQL das aprovações", text: $approverJQL, prompt: "a de origem")
            query("JQL do backlog", text: $backlogJQL, prompt: "o backlog do projeto")
            Button("Repor as pesquisas de origem") {
                jql = JiraConfig.defaultJQL
                approverJQL = JiraConfig.defaultApproverJQL
                backlogJQL = ""
            }
        }
    }

    private func query(_ title: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
            TextField(title, text: text, prompt: Text("vazio = \(prompt)"), axis: .vertical).labelsHidden()
                .lineLimit(2...4).font(.system(.callout, design: .monospaced)).multilineTextAlignment(.leading)
        }
    }

    private var sortDetail: String {
        switch JiraTaskSort(stored: sortRaw) {
        case .priority: "Da prioridade mais alta para a mais baixa."
        case .board: "A ordem do board da equipa no Jira."
        case .status: "Em curso, depois por fazer, por fim as que esperam por outros."
        case .updated: "A última alterada primeiro."
        }
    }

    private var templateDetail: String {
        switch choosingElements ? .custom : template {
        case .simple: "Ícone, chave, estado e responsável."
        case .complete: "Também a prioridade, os story points e o PR."
        case .custom: "Escolhe em baixo o que aparece."
        }
    }

    private var templateBinding: Binding<JiraRowTemplate> {
        Binding(
            get: { choosingElements ? .custom : template },
            set: { new in
                // Start from what is on screen, so picking «Personalizado» changes nothing by itself.
                if new == .custom, template != .custom {
                    rowCustom = Settings.jiraRowOptions(template: rowTemplate, custom: rowCustom).encoded
                }
                choosingElements = new == .custom
                rowTemplate = new.rawValue
            })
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
            choosingElements = true
        }
    }
}
