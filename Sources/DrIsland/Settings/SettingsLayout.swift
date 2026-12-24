import DrIslandCore
import SwiftUI

/// Where each block of the island goes: the number of columns, a preset, and each block's column, order and whether it
/// shows at all (the same hidden state as the eye on the island's «Editar» tiles).
struct LayoutPage: View {
    @AppStorage(SettingsKey.islandLayout) private var json = IslandLayoutConfig.vertical.encoded()
    @AppStorage(SettingsKey.islandDensity) private var density = IslandDensity.regular.rawValue

    @AppStorage(SettingsKey.islandStyle) private var style = IslandStyle.camadas.rawValue
    @AppStorage(SettingsKey.islandTextPercent) private var textPercent = IslandTextScale.standard

    private var layout: IslandLayoutConfig { IslandLayoutConfig.decode(json) }
    /// The island's width as drawn on the main screen: the style and the text size change it too.
    private var islandWidth: Double {
        layout.width(
            density: IslandDensity(stored: density), style: IslandStyle(rawValue: style) ?? .camadas,
            textScale: IslandTextScale.factor(percent: textPercent),
            available: Double(IslandLayout.availableWidth(NSScreen.main?.frame.width ?? 1440)))
    }
    private func save(_ layout: IslandLayoutConfig) { json = layout.encoded() }

    var body: some View {
        Form {
            Section {
                Picker("Colunas", selection: Binding(get: { layout.columnCount }, set: { save(layout.resized(to: $0)) })) {
                    Text("1").tag(1)
                    Text("2").tag(2)
                    Text("3").tag(3)
                }
                .pickerStyle(.segmented)
                HStack {
                    Text("Largura das colunas")
                    Slider(
                        value: Binding(get: { layout.extraColumnWidth }, set: { save(layout.withExtraColumnWidth($0)) }),
                        in: -60...IslandLayoutConfig.maxExtraColumnWidth, step: 5)
                    Text("\(Int(islandWidth)) pt").monospacedDigit().foregroundStyle(.secondary)
                        .frame(width: 64, alignment: .trailing)
                }
                HStack {
                    Button("Vertical") { save(layout.arranged(like: .vertical)) }
                    Button("Duas colunas") { save(layout.arranged(like: .twoColumns)) }
                    Button("Três colunas") { save(layout.arranged(like: .threeColumns)) }
                    Spacer()
                }
            } header: {
                Text("Disposição")
            } footer: {
                Text(
                    "A ilha tem sempre colunas do mesmo tamanho, centradas no notch. Por defeito, em Normal, 1 coluna mede 400 pt, 2 medem 660 e 3 medem 870 (em Compacto, 340, 560 e 740); o seletor acima alarga ou estreita todas as colunas (a largura total aparece à direita). A altura é a da coluna mais alta. Blocos sem conteúdo (sem atalhos), desligados em «Conteúdo» ou ocultos abaixo não ocupam espaço."
                )
            }
            ForEach(Array(layout.columns.enumerated()), id: \.offset) { index, column in
                Section(layout.columnCount == 1 ? "Blocos, de cima para baixo" : "Coluna \(index + 1)") {
                    if column.isEmpty {
                        Text("Vazia. Move blocos para aqui com o menu de cada bloco.").font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(column.filter { $0 != .alerts }, id: \.self) { block in row(block, in: column) }
                }
            }
            Section {
                HStack {
                    Button("Mostrar todos os blocos") { save(layout.withHidden([])) }.disabled(layout.hidden.isEmpty)
                    Button("Repor layout vertical") { save(layout.arranged(like: .vertical)) }
                    Spacer()
                }
            } footer: {
                Text(
                    "O interruptor de cada bloco oculta-o da ilha sem desligar a fonte e sem perder o lugar; o mesmo que o olho no modo «Editar» da ilha. Em Bento, os números no topo e o rodapé seguem as suas próprias opções. Os avisos estão sempre no sino do cabeçalho."
                )
            }
        }
        .formStyle(.grouped)
    }

    private func row(_ block: IslandBlock, in column: [IslandBlock]) -> some View {
        let shown = Binding(get: { !layout.isHidden(block) }, set: { save(layout.setting(block, hidden: !$0)) })
        return HStack(spacing: 10) {
            Image(systemName: block.icon).frame(width: 22).foregroundStyle(.tint)
            Text(block.title).foregroundStyle(shown.wrappedValue ? .primary : .secondary)
            if !shown.wrappedValue { Text("oculto").font(.caption).foregroundStyle(.secondary) }
            Spacer()
            if layout.columnCount > 1 {
                Menu("Mover para") {
                    ForEach(0..<layout.columnCount, id: \.self) { target in
                        Button("Coluna \(target + 1)") { save(layout.moving(block, toColumn: target)) }
                            .disabled(target == layout.column(of: block))
                    }
                }
                .menuStyle(.borderlessButton).fixedSize()
            }
            Button {
                save(layout.shifting(block, by: -1))
            } label: {
                Image(systemName: "chevron.up")
            }
            .disabled(column.first == block).buttonStyle(.borderless)
            Button {
                save(layout.shifting(block, by: 1))
            } label: {
                Image(systemName: "chevron.down")
            }
            .disabled(column.last == block).buttonStyle(.borderless)
            Toggle("Mostrar", isOn: shown).labelsHidden().toggleStyle(.switch).controlSize(.small)
                .help(LayoutEditing.visibilityHelp(hidden: !shown.wrappedValue, block: block))
        }
    }
}
