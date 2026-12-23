import DrIslandCore
import SwiftUI

struct EventsPage: View {
    @AppStorage(SettingsKey.alertComments) private var comments = true
    @AppStorage(SettingsKey.alertMerged) private var merged = true
    @AppStorage(SettingsKey.alertOnClose) private var onClose = false
    @AppStorage(SettingsKey.alertCIStarted) private var ciStarted = false
    @AppStorage(SettingsKey.alertJira) private var jira = true
    @AppStorage(SettingsKey.prMutes) private var mutesJSON = "[]"

    var body: some View {
        Form {
            Section {
                ToggleRow(
                    "Novos comentários e menções",
                    detail:
                        "Nos teus PRs, nos que estás a rever e em PRs de outros onde és mencionado. Os do CodeRabbit nos teus PRs avisam sempre, à parte.",
                    isOn: $comments)
                ToggleRow("PR teu com merge", isOn: $merged)
                ToggleRow("PRs que saem da lista", detail: "Fechados sem merge, ou um review pedido que desaparece.", isOn: $onClose)
                ToggleRow(
                    "CI a correr", detail: "Sempre que o CI de um PR teu arranca (a cada push). «CI falhou» e «CI passou» avisam sempre.",
                    isOn: $ciStarted)
            } header: {
                Text("Pull requests")
            } footer: {
                Text(
                    "Avisam sempre: PR teu aberto, review pedido (também quando é pedido de novo), CI falhou ou passou, aprovações (de pessoas e do CodeRabbit), comentários e pedidos de alterações do CodeRabbit, alterações pedidas, conflitos e, nos PRs que já reviste, novos commits e a aprovação da equipa."
                )
            }
            Section {
                ToggleRow("Tasks novas, mudanças de estado, comentários e mudanças de aprovadores", isOn: $jira)
            } header: {
                Text("Jira")
            }
            Section {
                let mutes = PRMutes.active(PRMutes.decode(mutesJSON))
                if mutes.isEmpty {
                    Text("Nenhum. Clica com o botão direito num PR na ilha para o silenciar.").font(.caption).foregroundStyle(.secondary)
                }
                ForEach(mutes) { mute in
                    HStack {
                        Image(systemName: mute.key.hasPrefix("repo:") ? "folder" : "arrow.triangle.pull").foregroundStyle(.secondary)
                        VStack(alignment: .leading) {
                            Text(mute.label)
                            Text(mute.until.map { "até \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "até reativares")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Reativar") { mutesJSON = PRMutes.encode(PRMutes.removing(key: mute.key, from: mutes)) }
                    }
                }
            } header: {
                Text("PRs e repositórios silenciados")
            }
        }
        .formStyle(.grouped)
    }
}
