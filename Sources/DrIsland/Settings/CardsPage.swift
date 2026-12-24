import DrIslandCore
import SwiftUI

/// What the open island shows and where: one switch per card, its column and its order (the same state as the island's
/// «Editar» mode).
struct CardsPage: View {
    private var cards = CardSwitches()
    @AppStorage(SettingsKey.islandDensity) private var density = IslandDensity.regular.rawValue
    @AppStorage(SettingsKey.islandStyle) private var style = IslandStyle.camadas.rawValue
    @AppStorage(SettingsKey.islandTextPercent) private var textPercent = IslandTextScale.standard
    @AppStorage(SettingsKey.githubEnabled) private var githubEnabled = true
    @AppStorage(SettingsKey.jiraEnabled) private var jiraEnabled = false
    @AppStorage(SettingsKey.showManagement) private var showManagement = true
    @AppStorage(SettingsKey.showOwner) private var showOwner = true
    @AppStorage(SettingsKey.showMusic) private var showMusic = true
    @AppStorage(SettingsKey.musicIndicator) private var musicIndicator = true

    init() {}

    private var layout: IslandLayoutConfig { cards.layout }
    /// The island's width as drawn on the main screen: the style and the text size change it too.
    private var islandWidth: Double {
        layout.width(
            density: IslandDensity(stored: density), style: IslandStyle(stored: style),
            textScale: IslandTextScale.factor(percent: textPercent),
            available: Double(IslandLayout.availableWidth(NSScreen.main?.frame.width ?? 1440)))
    }

    var body: some View {
        Form {
            Section {
                Picker("Colunas", selection: Binding(get: { layout.columnCount }, set: { cards.save(layout.resized(to: $0)) })) {
                    ForEach(1...IslandLayoutConfig.maxColumns, id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
                SliderRow(
                    title: "Largura da ilha", value: "\(Int(islandWidth)) pt",
                    number: Binding(get: { layout.extraColumnWidth }, set: { cards.save(layout.withExtraColumnWidth($0)) }),
                    range: -60...IslandLayoutConfig.maxExtraColumnWidth, step: 5)
                LabeledContent {
                    Button("Arrumar") { cards.save(layout.arranged(like: .preset(columns: layout.columnCount))) }
                } label: {
                    Text("Disposição recomendada")
                    Text("Põe os cards na ordem de origem, sem ligar nem desligar nenhum.")
                }
            } footer: {
                SectionNote("Também podes arrastar os cards na própria ilha: abre-a e clica no lápis.")
            }
            ForEach(Array(layout.columns.enumerated()), id: \.offset) { index, column in
                Section(layout.columnCount == 1 ? "Cards" : "Coluna \(index + 1)") {
                    let blocks = column.filter { $0 != .alerts }  // the alerts live under the header bell
                    if blocks.isEmpty {
                        Text("Vazia. Usa «Mover» num card para o pôr aqui.").foregroundStyle(.secondary)
                    }
                    ForEach(blocks, id: \.self) { row($0, in: blocks) }
                }
            }
            Section("Mais na ilha") {
                ToggleRow(
                    "Página «Gestão»", detail: "Os gráficos da sprint, numa segunda página da ilha. Precisa do Jira.", isOn: $showManagement
                )
                ToggleRow(
                    "Dono nas linhas", detail: "As iniciais de quem tem o PR ou a task, quando não és tu.", isOn: $showOwner)
                ToggleRow(
                    "Música com a ilha fechada",
                    detail: showMusic
                        ? "Enquanto toca, a ilha cresce para a esquerda com o botão de pausa." : "Liga primeiro o card «Música», em cima.",
                    isOn: $musicIndicator
                )
                .disabled(!showMusic)
            }
        }
        .formStyle(.grouped)
    }

    private func row(_ block: IslandBlock, in column: [IslandBlock]) -> some View {
        let card = cards.current(block)
        return HStack(spacing: 10) {
            Image(systemName: block.icon).frame(width: 22).foregroundStyle(card.isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(block.title).foregroundStyle(card.isOn ? .primary : .secondary)
                if let source = missingSource(block) {
                    HStack(spacing: 6) {
                        Text("\(source.title) desligado").foregroundStyle(.orange)
                        Button("Ligar…") { SettingsPage.open(source) }.buttonStyle(.link)
                    }
                    .font(.caption)
                } else {
                    Text(cards.isHeldOutside(block) ? "\(summary(block)) \(heldOutsideNote(block))" : summary(block))
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            moveControls(block, in: column)
            Toggle("Mostrar «\(block.title)»", isOn: cards.binding(block)).labelsHidden().toggleStyle(.switch)
                .disabled(!card.canSwitch)
        }
    }

    @ViewBuilder private func moveControls(_ block: IslandBlock, in column: [IslandBlock]) -> some View {
        if layout.columnCount > 1 {
            Menu("Mover") {
                ForEach(0..<layout.columnCount, id: \.self) { target in
                    Button("Para a coluna \(target + 1)") { cards.save(layout.moving(block, toColumn: target)) }
                        .disabled(target == layout.column(of: block))
                }
            }
            .menuStyle(.borderlessButton).fixedSize()
        }
        Button {
            swap(block, with: -1, in: column)
        } label: {
            Image(systemName: "chevron.up")
        }
        .disabled(column.first == block).buttonStyle(.borderless).accessibilityLabel("Subir «\(block.title)»")
        Button {
            swap(block, with: 1, in: column)
        } label: {
            Image(systemName: "chevron.down")
        }
        .disabled(column.last == block).buttonStyle(.borderless).accessibilityLabel("Descer «\(block.title)»")
    }

    /// One place up or down among the cards listed here: past the alerts block, which has a place but no row.
    private func swap(_ block: IslandBlock, with offset: Int, in column: [IslandBlock]) {
        guard let own = column.firstIndex(of: block), column.indices.contains(own + offset) else { return }
        let index = layout.column(of: block)
        guard let target = layout.columns[index].firstIndex(of: column[own + offset]) else { return }
        cards.save(layout.inserting(block, column: index, at: target))
    }

    /// The source this card reads, when it is off: then the card stays empty whatever its own switch says.
    private func missingSource(_ block: IslandBlock) -> SettingsPage? {
        switch block {
        case .pullRequests: githubEnabled ? nil : .github
        case .sprint, .jira, .backlog: jiraEnabled ? nil : .jira
        default: nil
        }
    }

    private func heldOutsideNote(_ block: IslandBlock) -> String {
        block == .music ? "Em Bento, no rodapé." : "Em Bento, nos números do topo."
    }

    private func summary(_ block: IslandBlock) -> String {
        switch block {
        case .claude: "O uso da sessão e da semana."
        case .pullRequests: "Os teus PRs e os que esperam o teu review."
        case .sprint: "A sprint ativa, o tempo que falta e as tuas tasks."
        case .backlog: "As próximas sprints e as tasks sem sprint."
        case .jira: "As tuas tasks fora da sprint e as aprovações."
        case .focus: "Temporizador de foco e pausas."
        case .history: "O pico de uso do Claude em cada dia."
        case .music: "O que está a tocar, com os botões de controlo."
        case .briefing: "O que mudou desde o dia anterior. Só aparece quando há resumo."
        case .timeline: "Os eventos de hoje, hora a hora."
        case .alerts: "No sino do cabeçalho."
        }
    }
}
