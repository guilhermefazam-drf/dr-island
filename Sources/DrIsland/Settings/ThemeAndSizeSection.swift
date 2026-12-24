import DrIslandCore
import SwiftUI

/// «Aparência» › «Tema e tamanho»: the island's colour theme, its size (Normal / Compacto), the shortcut that switches
/// it and the text size.
struct ThemeAndSizeSection: View {
    @AppStorage(SettingsKey.islandTheme) private var themeName = IslandTheme.classico.rawValue
    @AppStorage(SettingsKey.islandGlass) private var glass = false
    @AppStorage(SettingsKey.islandDensity) private var density = IslandDensity.regular.rawValue
    @AppStorage(SettingsKey.islandTextPercent) private var textPercent = IslandTextScale.standard
    @AppStorage(SettingsKey.islandStyle) private var style = IslandStyle.camadas.rawValue
    @AppStorage(SettingsKey.densityHotKey) private var densityHotKey = HotKeyOption.off.rawValue
    @AppStorage(SettingsKey.hotKey) private var hotKey = HotKeyOption.default.rawValue

    var body: some View {
        Section("Tema e tamanho") {
            LabeledContent("Tema") {
                HStack(spacing: 12) {
                    ForEach(IslandTheme.allCases, id: \.rawValue) { theme in
                        Button {
                            themeName = theme.rawValue
                        } label: {
                            VStack(spacing: 4) {
                                ThemeThumbnail(theme: theme, selected: IslandTheme(stored: themeName) == theme)
                                Text(theme.title).font(.caption)
                                    .foregroundStyle(IslandTheme(stored: themeName) == theme ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Toggle("Liquid Glass", isOn: $glass).disabled(!IslandGlass.isAvailable)
            Text(
                IslandGlass.isAvailable
                    ? "O corpo da ilha fica em vidro e deixa ver o ecrã por trás; a faixa do notch continua preta. Desliga-se sozinho com «Reduzir transparência»."
                    : "Precisa do macOS 26 ou mais recente."
            )
            .font(.caption).foregroundStyle(.secondary)
            Picker("Estilo", selection: $style) {
                ForEach(IslandStyle.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            Text(
                IslandStyle(stored: style) == .bento
                    ? "Bento: números grandes em cima (Claude, PRs, sprint, foco), as listas por baixo, os avisos numa faixa e a música no rodapé."
                    : "Camadas: os teus blocos nas colunas que escolheste em «Layout»."
            )
            .font(.caption).foregroundStyle(.secondary)
            Picker("Tamanho", selection: $density) {
                ForEach(IslandDensity.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            Text("O Compacto tem cards mais pequenos e linhas de uma só linha.").font(.caption).foregroundStyle(.secondary)
            SliderRow(
                title: "Tamanho da letra", value: "\(Int(textPercent)) %", number: $textPercent, range: IslandTextScale.range,
                step: IslandTextScale.step)
            Text("As linhas, os cards e a largura da ilha crescem com a letra. A mini ilha dos avisos fica igual.")
                .font(.caption).foregroundStyle(.secondary)
            Picker("Atalho para alternar o tamanho", selection: $densityHotKey) {
                ForEach(HotKeyOption.allCases, id: \.rawValue) { option in
                    Text(option.title).tag(option.rawValue)
                        .selectionDisabled(option != .off && option.rawValue == hotKey)
                }
            }
        }
    }
}
