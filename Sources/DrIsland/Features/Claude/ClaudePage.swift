import DrIslandCore
import SwiftUI

struct ClaudePage: View {
    let store: UsageStore
    let costStore: CostStore
    @AppStorage(SettingsKey.claudeGauge) private var gauge = "bar"
    @AppStorage(SettingsKey.showWeekly) private var showWeekly = true
    @AppStorage(SettingsKey.showForecast) private var forecast = true
    @AppStorage(SettingsKey.showCost) private var showCost = false
    @AppStorage(SettingsKey.costEnabled) private var costEnabled = true
    @AppStorage(SettingsKey.amberThreshold) private var amber = 60.0
    @AppStorage(SettingsKey.redThreshold) private var red = 85.0
    @AppStorage(SettingsKey.workStart) private var workStart = WeeklyPace.defaultWorkStartMinute
    @AppStorage(SettingsKey.claudeRefreshSeconds) private var refresh = 120.0
    @AppStorage(SettingsKey.modelPrices) private var pricesJSON = PriceTable.standard.encoded()
    @State private var testing = false
    @State private var testResult: String?

    var body: some View {
        Form {
            Section("Ligação") {
                ConnectionRow(state: ConnectionState(claude: store))
                TestRow(title: "Testar ligação", running: testing, result: testResult) { Task { await test() } }
            }
            Section("O que mostrar no card") {
                CardOffRow(.claude)
                Picker("Medidor da sessão", selection: $gauge) {
                    Text("Barra").tag("bar")
                    Text("Anel").tag("ring")
                }
                .pickerStyle(.segmented)
                ToggleRow("Uso da semana", isOn: $showWeekly)
                ToggleRow("Previsão de esgotamento", detail: "«Esgota às HH:mm», só se for antes de a sessão reiniciar.", isOn: $forecast)
                ToggleRow(
                    "Tokens e custo",
                    detail: costEnabled ? "O consumo de hoje e dos últimos 7 dias." : "Liga primeiro o cálculo, em baixo.",
                    isOn: $showCost
                )
                .disabled(!costEnabled)
            }
            Section {
                SliderRow(title: "Âmbar a partir de", value: "\(Int(amber))%", number: $amber, range: 10...100, step: 5)
                SliderRow(title: "Vermelho a partir de", value: "\(Int(max(red, amber)))%", number: $red, range: 10...100, step: 5)
                DatePicker(selection: $workStart.clockTime, displayedComponents: .hourAndMinute) {
                    Text("Início do dia de trabalho")
                    Text("A semana reparte-se por 5 dias de 8 horas, com 1 hora de almoço.")
                }
            } header: {
                Text("Cores e ritmo")
            } footer: {
                SectionNote("As cores valem para o medidor e para a borda do notch.")
            }
            CostSection(costStore: costStore)
            AdvancedSection(summary: "Intervalo de leitura, estimativa local e preços") {
                SliderRow(title: "Ler a cada", value: "\(Int(refresh)) s", number: $refresh, range: 60...600, step: 30)
                LocalEstimateSettings()
                if costEnabled {
                    ForEach([ModelFamily.opus, .sonnet, .haiku], id: \.self) { ModelPriceRow(family: $0, pricesJSON: $pricesJSON) }
                    LabeledContent {
                        Button("Repor preços") { pricesJSON = PriceTable.standard.encoded() }
                    } label: {
                        Text("Preços de origem")
                        Text("Em dólares por milhão de tokens. Confirma-os em anthropic.com/pricing.")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .task { await costStore.refresh() }
        .onChange(of: pricesJSON) { _, _ in Task { await costStore.refresh() } }
        .onChange(of: costEnabled) { _, _ in Task { await costStore.refresh() } }
    }

    private func test() async {
        testing = true
        defer { testing = false }
        do {
            let usage = try await UsageClient().fetch()
            testResult = "OK — sessão a \(Int(((usage.session?.fraction ?? 0) * 100).rounded()))%"
        } catch UsageError.noCredentials {
            testResult = "Sem credenciais: faz login no Claude Code."
        } catch UsageError.unauthorized {
            testResult = "Token expirado: abre o Claude Code para renovar."
        } catch {
            testResult = "Falhou: \(error)"
        }
    }
}
