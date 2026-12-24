import DrIslandCore
import SwiftUI

struct AppearancePage: View {
    @AppStorage(SettingsKey.showBorder) private var showBorder = true
    @AppStorage(SettingsKey.borderThickness) private var thickness = 3.0
    @AppStorage(SettingsKey.borderAnimation) private var borderAnimation = true
    @AppStorage(SettingsKey.claudeUpdateAnimation) private var updateAnimation = true
    @AppStorage(SettingsKey.claudeNewSessionAnimation) private var newSessionAnimation = true
    @AppStorage(SettingsKey.notchWidthAdjust) private var widthAdjust = 0.0
    @AppStorage(SettingsKey.notchHeightAdjust) private var heightAdjust = 0.0
    @AppStorage(SettingsKey.animSpeed) private var animSpeed = Settings.defaultAnimSpeed
    @AppStorage(SettingsKey.animBounce) private var animBounce = Settings.defaultAnimBounce
    @AppStorage(SettingsKey.animCollapseDelay) private var collapseDelay = Settings.defaultCollapseDelay
    @AppStorage(SettingsKey.animEffect) private var effectName = IslandEffect.default.rawValue

    private var detected: String {
        guard let screen = IslandController.targetScreen() else { return "Sem ecrã" }
        let m = IslandController.detectedMetrics(for: screen)
        let size = "\(Int(m.width.rounded()))×\(Int(m.height.rounded())) pt"
        return m.hasNotch ? "\(screen.localizedName): \(size)" : "\(screen.localizedName): sem notch (pílula \(size))"
    }

    var body: some View {
        Form {
            ThemeAndSizeSection()
            Section("Borda do notch") {
                ToggleRow(
                    "Mostrar a borda", detail: "Enche à medida que gastas a sessão do Claude e ganha cor com música.", isOn: $showBorder)
                if showBorder {
                    SliderRow(title: "Espessura", value: "\(Int(thickness)) pt", number: $thickness, range: 1...8, step: 1)
                    ToggleRow("Borda animada com música", detail: "As cores correm devagar enquanto toca.", isOn: $borderAnimation)
                    ToggleRow("Brilho a cada leitura do Claude", isOn: $updateAnimation)
                    ToggleRow("Cometa quando começa uma sessão nova", isOn: $newSessionAnimation)
                }
            }
            Section("Abrir e fechar") {
                Picker(selection: $effectName) {
                    ForEach(IslandEffect.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
                } label: {
                    Text("Efeito")
                    Text(IslandEffect(stored: effectName).summary)
                }
                Button("Ver o efeito na ilha") { NotificationCenter.default.post(name: .islandPreviewEffect, object: nil) }
            }
            AdvancedSection(summary: "Velocidade da animação e medida do notch") {
                SliderRow(
                    title: "Velocidade", value: "\(animSpeed.formatted(.number.precision(.fractionLength(1))))×", number: $animSpeed,
                    range: 0.5...3, step: 0.1)
                SliderRow(
                    title: "Elasticidade", value: "\(Int((animBounce * 100).rounded()))%", number: $animBounce, range: 0...1, step: 0.05)
                SliderRow(
                    title: "Espera antes de fechar", value: "\(collapseDelay.formatted(.number.precision(.fractionLength(2)))) s",
                    number: $collapseDelay, range: 0...1, step: 0.05)
                Button("Repor a animação de origem") {
                    animSpeed = Settings.defaultAnimSpeed
                    animBounce = Settings.defaultAnimBounce
                    collapseDelay = Settings.defaultCollapseDelay
                    effectName = IslandEffect.default.rawValue
                }
                LabeledContent("Notch detetado", value: detected)
                SliderRow(
                    title: "Ajuste da largura do notch", value: "\(widthAdjust.formatted(.number.precision(.fractionLength(1)))) pt",
                    number: $widthAdjust, range: -20...20, step: 0.5)
                SliderRow(
                    title: "Ajuste da altura do notch", value: "\(heightAdjust.formatted(.number.precision(.fractionLength(1)))) pt",
                    number: $heightAdjust, range: -10...10, step: 0.5)
                Button("Usar a medida detetada") {
                    widthAdjust = 0; heightAdjust = 0
                }
                .disabled(widthAdjust == 0 && heightAdjust == 0)
            }
        }
        .formStyle(.grouped)
        .onChange(of: effectName) { _, _ in
            NotificationCenter.default.post(name: .islandPreviewEffect, object: nil)
        }
    }
}
