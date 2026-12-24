import AppKit
import DrIslandCore
import SwiftUI

/// «Geral» › «Cópia de segurança»: where the alert history (and, on the gist, the settings) is backed up and shared
/// with the user's other Macs.
struct BackupSection: View {
    let sync: HistorySyncStore
    @AppStorage(SettingsKey.historySyncMode) private var modeRaw = HistorySyncMode.gist.rawValue
    @AppStorage(SettingsKey.settingsSyncEnabled) private var settingsSync = true
    @State private var confirmLocal = false
    @State private var oneDriveFound = !OneDriveBackup.roots().isEmpty

    private var mode: HistorySyncMode { HistorySyncMode(rawValue: modeRaw) ?? .gist }

    /// Choosing "só neste Mac" asks first: it means no backup.
    private var modeBinding: Binding<HistorySyncMode> {
        Binding(
            get: { mode },
            set: { new in
                guard new != mode, new != .oneDrive || oneDriveFound else { return }
                if new == .local { confirmLocal = true } else { modeRaw = new.rawValue; sync.syncNow() }
            })
    }

    var body: some View {
        Section {
            Picker("Guardar o histórico em", selection: modeBinding) {
                Text(HistorySyncMode.gist.title).tag(HistorySyncMode.gist)
                Text(oneDriveFound ? HistorySyncMode.oneDrive.title : "OneDrive (não encontrado)").tag(HistorySyncMode.oneDrive)
                Text(HistorySyncMode.local.title).tag(HistorySyncMode.local)
            }
            if mode == .gist {
                ToggleRow(
                    "Guardar também as definições",
                    detail: "Os teus outros Macs ficam iguais a este. O token do Jira e o que é próprio de cada Mac não vão.",
                    isOn: $settingsSync
                )
                .onChange(of: settingsSync) { _, on in if on { sync.syncNow() } }
            }
            if mode != .local {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        historyStatus
                        if mode == .gist, settingsSync { settingsStatus }
                    }
                    Spacer()
                    if let location = sync.location {
                        Button(mode == .gist ? "Abrir gist" : "Mostrar pasta") { NSWorkspace.shared.open(location) }
                    }
                    Button("Sincronizar agora") { sync.syncNow() }.disabled(sync.status == .syncing)
                }
            }
        } header: {
            Text("Cópia de segurança")
        } footer: {
            SectionNote(footer)
        }
        .onAppear { oneDriveFound = !OneDriveBackup.roots().isEmpty }
        .confirmationDialog("Guardar o histórico só neste Mac?", isPresented: $confirmLocal) {
            Button("Guardar só neste Mac", role: .destructive) {
                modeRaw = HistorySyncMode.local.rawValue; sync.syncNow()
            }
        } message: {
            Text("Se mudares de Mac ou reinstalares a app, perdes o histórico. A cópia que já existe no gist ou no OneDrive não é apagada.")
        }
    }

    private var footer: String {
        switch mode {
        case .gist:
            "Um gist secreto na tua conta do GitHub: não aparece no teu perfil nem em pesquisas, mas quem tiver o link consegue abri-lo."
        case .oneDrive: "Um ficheiro por Mac na pasta «\(OneDriveBackup.folderName)» do teu OneDrive."
        case .local: "Sem cópia de segurança: o histórico e as definições ficam só neste Mac."
        }
    }

    @ViewBuilder private var historyStatus: some View {
        switch sync.status {
        case .idle, .off: Text("Ainda não sincronizado").foregroundStyle(.secondary)
        case .syncing:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small); Text("A sincronizar…")
            }.foregroundStyle(.secondary)
        case .ok(let date):
            Label("Histórico guardado às \(date.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle")
                .foregroundStyle(.secondary)
        case .failed(let message):
            Label(message + " O histórico continua guardado neste Mac.", systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
        }
    }

    @ViewBuilder private var settingsStatus: some View {
        switch sync.settingsStatus {
        case .idle, .off, .syncing: EmptyView()
        case .ok(let date):
            Label("Definições guardadas às \(date.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle")
                .foregroundStyle(.secondary)
        case .failed(let message):
            Label(message + " As definições continuam guardadas neste Mac.", systemImage: "exclamationmark.triangle")
                .foregroundStyle(.orange)
        }
    }
}
