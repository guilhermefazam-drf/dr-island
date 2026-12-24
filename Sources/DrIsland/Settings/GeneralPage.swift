import DrIslandCore
import ServiceManagement
import SwiftUI

struct GeneralPage: View {
    let sync: HistorySyncStore
    @AppStorage(SettingsKey.showIsland) private var showIsland = true
    @AppStorage(SettingsKey.expandOnHover) private var expandOnHover = true
    @AppStorage(SettingsKey.hotKey) private var hotKey = HotKeyOption.default.rawValue
    @AppStorage(SettingsKey.densityHotKey) private var densityHotKey = HotKeyOption.off.rawValue
    @AppStorage(SettingsKey.showOnAllScreens) private var showOnAllScreens = true
    @AppStorage(SettingsKey.targetScreen) private var targetScreen = "notch"
    @AppStorage(SettingsKey.menuBarText) private var menuBarText = false
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchError: String?

    var body: some View {
        Form {
            Section {
                ToggleRow("Abrir ao iniciar sessão no Mac", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enabled in setLaunchAtLogin(enabled) }
                if let launchError { Text(launchError).font(.caption).foregroundStyle(.red) }
                ToggleRow("Mostrar a ilha", detail: "Desligada, a app fica só na barra de menu.", isOn: $showIsland)
                ToggleRow("Abrir ao passar o rato no notch", isOn: $expandOnHover)
                ToggleRow("Uso do Claude na barra de menu", detail: "A percentagem da sessão, ao lado do ícone.", isOn: $menuBarText)
            }
            Section("Ecrãs") {
                ToggleRow("Mostrar em todos os ecrãs", detail: "Sem notch, a ilha é uma pílula no topo.", isOn: $showOnAllScreens)
                if showOnAllScreens {
                    ScreenToggles()
                } else {
                    Picker("Mostrar só no ecrã", selection: $targetScreen) {
                        Text("Com notch (automático)").tag("notch")
                        Text("Principal").tag("main")
                    }
                }
                ScreenPlacementRows()
            }
            Section("Atalhos de teclado") {
                hotKeyPicker("Abrir e fechar a ilha", selection: $hotKey, taken: densityHotKey)
                hotKeyPicker("Trocar entre Normal e Compacto", selection: $densityHotKey, taken: hotKey)
            }
            BackupSection(sync: sync)
        }
        .formStyle(.grouped)
    }

    /// The two shortcuts cannot be the same: the other one's combination is not selectable.
    private func hotKeyPicker(_ title: String, selection: Binding<String>, taken: String) -> some View {
        Picker(title, selection: selection) {
            ForEach(HotKeyOption.allCases, id: \.rawValue) { option in
                Text(option.title).tag(option.rawValue)
                    .selectionDisabled(option != .off && option.rawValue == taken)
            }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        // Also called when a failed change puts the switch back: nothing to do then.
        let status = SMAppService.mainApp.status
        if enabled ? status == .enabled : (status == .notRegistered || status == .notFound) { return }
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            launchError = nil
        } catch {
            launchError = "Não foi possível alterar: \(error.localizedDescription)"
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}
