import DrIslandCore
import SwiftUI

/// «Claude» › «Custo»: whether costs are worked out at all, and what was used lately.
struct CostSection: View {
    let costStore: CostStore
    @AppStorage(SettingsKey.costEnabled) private var enabled = true

    var body: some View {
        Section {
            ToggleRow("Calcular o custo", detail: "Soma os tokens dos registos locais do Claude Code.", isOn: $enabled)
            if enabled {
                row("Hoje", costStore.snapshot.today.total)
                row("Últimos 7 dias", costStore.snapshot.week.total)
                row("Últimos 14 dias", costStore.snapshot.fortnight.total)
                ForEach(ModelFamily.allCases, id: \.self) { family in
                    if let line = costStore.snapshot.fortnight.byFamily[family] { row("\(family.title) · 14 dias", line) }
                }
            }
        } header: {
            Text("Custo")
        } footer: {
            if enabled { SectionNote("É o equivalente aos preços da API. Com uma subscrição não pagas isto: serve para medir o consumo.") }
        }
    }

    private func row(_ title: String, _ line: CostSummary.Line) -> some View {
        LabeledContent(title) {
            Text("\(UsageCost.compactTokens(line.tokens)) tok · ≈ \(UsageCost.dollars(line.cost))").monospacedDigit()
        }
    }
}
