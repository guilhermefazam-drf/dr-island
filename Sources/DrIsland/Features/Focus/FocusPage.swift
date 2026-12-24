import DrIslandCore
import SwiftUI

struct FocusPage: View {
    @AppStorage(SettingsKey.focusMinutes) private var focus = 25
    @AppStorage(SettingsKey.focusShortBreak) private var shortBreak = 5
    @AppStorage(SettingsKey.focusLongBreak) private var longBreak = 15
    @AppStorage(SettingsKey.focusRounds) private var rounds = 4
    @AppStorage(SettingsKey.focusAutoStart) private var autoStart = false

    var body: some View {
        Form {
            Section {
                CardOffRow(.focus)
                Stepper("Foco: \(focus) min", value: $focus, in: 5...120, step: 5)
                Stepper("Pausa curta: \(shortBreak) min", value: $shortBreak, in: 1...30)
                Stepper("Pausa longa: \(longBreak) min", value: $longBreak, in: 5...60, step: 5)
                Stepper("Pausa longa a cada \(rounds) rondas", value: $rounds, in: 2...8)
                ToggleRow(
                    "Começar a fase seguinte sozinho", detail: "Desligado, o temporizador espera por ti no fim de cada fase.",
                    isOn: $autoStart)
            } header: {
                Text("Temporizador")
            } footer: {
                SectionNote("O fim de cada fase avisa como escolheste em «Avisos». A contar, o tempo aparece na barra de menu.")
            }
        }
        .formStyle(.grouped)
    }
}
