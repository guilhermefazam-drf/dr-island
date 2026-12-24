import SwiftUI

/// What the app is, what it reads and where the data goes; and, on the other tab, the error log.
struct AboutPage: View {
    enum Tab: String { case about, log }
    @AppStorage(SettingsKey.aboutTab) private var tab = Tab.about
    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }

    var body: some View {
        Form {
            Section {
                Picker("Mostrar", selection: $tab) {
                    Text("Acerca").tag(Tab.about)
                    Text("Registo de erros").tag(Tab.log)
                }
                .pickerStyle(.segmented).labelsHidden()
            }
            switch tab {
            case .about: about
            case .log: ErrorLogSections()
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder private var about: some View {
        Section {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().interpolation(.high).frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Dr Island").font(.title2.weight(.semibold))
                    Text("Versão \(version) · Doutor Finanças").font(.caption).foregroundStyle(.secondary)
                    Text("O dia de trabalho da equipa de desenvolvimento, no notch do MacBook.")
                }
            }
        }
        Section("De onde vêm os dados") {
            source(
                "gauge.with.dots.needle.50percent", "Claude",
                "Lê o uso na Anthropic com o login do Claude Code. O custo vem dos registos locais em ~/.claude/projects.")
            source("arrow.triangle.pull", "GitHub", "Lê os PRs através do gh, com a tua sessão. A app não guarda nenhum token do GitHub.")
            source("checklist", "Jira", "Lê as tasks com o teu API token. Nunca cria, edita, transita nem comenta nada.")
            source("music.note", "Música", "O Spotify e a Música por AppleScript; o resto, pelo «Em reprodução» do macOS.")
        }
        Section("Privacidade") {
            bullet("Tudo corre no teu Mac. Não há servidor da app nem telemetria.")
            bullet(
                "Só liga à Anthropic, ao GitHub, ao teu site do Jira e às capas do Spotify. A cópia de segurança, se a ligares, vai para o teu gist ou para o teu OneDrive."
            )
            bullet("O token do Jira fica no Keychain e nunca é copiado nem registado.")
        }
    }

    private func source(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).frame(width: 22).foregroundStyle(.tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                Text(text).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("•").foregroundStyle(.secondary)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
