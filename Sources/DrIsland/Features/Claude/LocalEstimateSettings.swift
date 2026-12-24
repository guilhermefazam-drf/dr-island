import DrIslandCore
import SwiftUI

/// «Claude» › «Avançado»: the estimate from the local logs that fills in while the API limits the requests, and its
/// calibration.
struct LocalEstimateSettings: View {
    @AppStorage(SettingsKey.claudeLocalFallback) private var localFallback = true
    @AppStorage(SettingsKey.claudeManualLimit) private var manualLimit = 0.0
    @State private var percent = ""
    @State private var result: String?

    private var typedPercent: Double? { Double(percent.replacingOccurrences(of: ",", with: ".")) }

    var body: some View {
        ToggleRow(
            "Estimar quando a API não responde", detail: "Usa os registos locais do Claude Code. O valor aparece com ≈.",
            isOn: $localFallback)
        if localFallback {
            LabeledContent {
                TextField("Limite da sessão", value: $manualLimit, format: .number).labelsHidden()
                    .multilineTextAlignment(.trailing).frame(maxWidth: 140)
            } label: {
                Text("Limite da sessão, em tokens")
                Text("0 = automático, a partir das leituras reais.")
            }
            LabeledContent {
                HStack {
                    TextField("Percentagem", text: $percent, prompt: Text("%")).labelsHidden()
                        .multilineTextAlignment(.trailing).frame(width: 64)
                    Button("Calibrar") { Task { await calibrate() } }.disabled(typedPercent == nil)
                }
            } label: {
                Text("Acertar a estimativa")
                Text(result ?? "Escreve a percentagem que vês no /usage do Claude Code.")
            }
        }
    }

    /// Sets the 100% reference from the real percentage the user reads in Claude Code's /usage.
    private func calibrate() async {
        guard let typedPercent else { return }
        let now = Date()
        let tokens = LocalUsageEstimator.estimate(blocks: await LocalUsageScanner.scan(now: now), now: now).sessionTokens
        if let limit = LocalUsageEstimator.calibratedLimit(realPercent: typedPercent, localTokens: tokens) {
            Settings.usageCalibrationLimit = limit
            manualLimit = 0
            result = "Calibrado: 100% ≈ \(Int(limit).formatted()) tokens."
            percent = ""
        } else {
            result = "Precisa de pelo menos 3% e de atividade nesta sessão."
        }
    }
}
