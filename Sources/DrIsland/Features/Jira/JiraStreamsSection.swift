import DrIslandCore
import SwiftUI

/// «Jira» › «Sprints»: the streams (boards) whose active sprints the island shows.
struct JiraStreamsSection: View {
    @AppStorage(SettingsKey.jiraSprintBoards) private var sprintBoards = ""
    @State private var boards: [JiraBoard] = []
    @State private var message: String?
    @State private var loading = false

    private var chosen: Set<Int> { BoardParser.parseIDs(sprintBoards) }

    var body: some View {
        Section {
            LabeledContent {
                HStack(spacing: 10) {
                    if loading { ProgressView().controlSize(.small) }
                    if !chosen.isEmpty { Button("Automático") { sprintBoards = "" } }
                    Button(boards.isEmpty ? "Escolher…" : "Atualizar a lista") { Task { await load() } }.disabled(loading)
                }
            } label: {
                Text("Streams (boards)")
                Text(message ?? summary)
            }
            ForEach(boards) { board in
                Toggle(
                    board.name,
                    isOn: Binding(
                        get: { chosen.contains(board.id) },
                        set: { on in
                            var ids = chosen
                            if on { ids.insert(board.id) } else { ids.remove(board.id) }
                            sprintBoards = BoardParser.format(ids)
                        }))
            }
        } header: {
            Text("Sprints")
        }
    }

    private var summary: String {
        switch chosen.count {
        case 0: "Automático: as streams onde tens tasks."
        case 1: "1 stream escolhida."
        default: "\(chosen.count) streams escolhidas."
        }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        let token = await Task.detached { SecretStore.read(account: Settings.jiraTokenAccount) ?? "" }.value
        do {
            boards = try await JiraClient().fetchBoards(Settings.jiraConfig(token: token))
            message = boards.isEmpty ? "Nenhum board scrum encontrado." : nil
        } catch {
            message = "Não foi possível ler os boards: \(error)"
        }
    }
}
