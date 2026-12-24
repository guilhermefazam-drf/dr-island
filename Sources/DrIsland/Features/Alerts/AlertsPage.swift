import DrIslandCore
import SwiftUI

/// What to be told about, how, and when to stay quiet, in that order.
struct AlertsPage: View {
    @AppStorage(SettingsKey.alertPulse) private var pulse = true
    @AppStorage(SettingsKey.alertDot) private var dot = true
    @AppStorage(SettingsKey.alertRow) private var row = true
    @AppStorage(SettingsKey.alertBanner) private var banner = false
    @AppStorage(SettingsKey.alertPeekFullscreen) private var peekFullscreen = false
    @AppStorage(SettingsKey.alertPeekAllScreens) private var peekAllScreens = false
    @AppStorage(SettingsKey.alertConfetti) private var confetti = true
    @AppStorage(SettingsKey.alertNotification) private var notification = false
    @AppStorage(SettingsKey.alertSound) private var sound = false
    @AppStorage(SettingsKey.quietEnabled) private var quietEnabled = false
    @AppStorage(SettingsKey.quietStart) private var quietStart = 22 * 60
    @AppStorage(SettingsKey.quietEnd) private var quietEnd = 8 * 60
    @AppStorage(SettingsKey.quietFocus) private var quietFocus = true
    @AppStorage(SettingsKey.quietMuted) private var muted = false

    var body: some View {
        Form {
            AlertEventsSections()
            Section {
                ToggleRow("Pulso na borda", detail: "Vermelho falhou, laranja atenção, azul novidade, verde bom.", isOn: $pulse)
                ToggleRow("Ponto ao lado do notch", detail: "Fica até abrires a ilha.", isOn: $dot)
                ToggleRow("Destacar a linha", detail: "Uma etiqueta no PR ou na task que mudou.", isOn: $row)
                ToggleRow("Mini ilha", detail: "Desce do notch uns segundos com o que mudou.", isOn: $banner)
                if banner {
                    ToggleRow("Mini ilha por cima de apps em ecrã inteiro", isOn: $peekFullscreen)
                    if NSScreen.screens.count > 1 {
                        ToggleRow("Mini ilha em todos os ecrãs", detail: "Desligado, só no ecrã onde está o rato.", isOn: $peekAllScreens)
                    }
                    ToggleRow("Celebrações na mini ilha", detail: "Confetti quando um PR é aprovado ou tem merge.", isOn: $confetti)
                }
                ToggleRow("Notificação do macOS", isOn: $notification)
                ToggleRow("Som", isOn: $sound)
            } header: {
                Text("Como avisar")
            }
            Section {
                ToggleRow("Silenciar agora", detail: "Até desligares esta opção.", isOn: $muted)
                ToggleRow("Horário silencioso", isOn: $quietEnabled)
                if quietEnabled {
                    DatePicker("Das", selection: $quietStart.clockTime, displayedComponents: .hourAndMinute)
                    DatePicker("Às", selection: $quietEnd.clockTime, displayedComponents: .hourAndMinute)
                }
                ToggleRow(
                    "Respeitar o Focus do macOS", detail: "Para o som, a app precisa de «Acesso total ao disco» nas Definições do Sistema.",
                    isOn: $quietFocus)
            } header: {
                Text("Não incomodar")
            } footer: {
                SectionNote("Cala o som e as notificações. O resto dos avisos continua.")
            }
            Section {
                HStack {
                    Button("Aviso") { NotificationCenter.default.post(name: .prAlertTest, object: nil) }
                    Button("Celebração") { NotificationCenter.default.post(name: .prConfettiTest, object: nil) }
                    Button("Review aprovado") {
                        NotificationCenter.default.post(name: .prAlertTest, object: PRChange.Kind.reviewApproved.rawValue)
                    }
                    Button("Sessão nova do Claude") { NotificationCenter.default.post(name: .newSessionTest, object: nil) }
                    Spacer(minLength: 0)
                }
            } header: {
                Text("Experimentar na ilha")
            } footer: {
                SectionNote("Cada teste usa as opções acima.")
            }
        }
        .formStyle(.grouped)
        .onChange(of: notification) { _, on in if on { PRAlerts.requestNotificationPermission() } }
    }
}
