import DrIslandCore
import SwiftUI

/// «Aparência» › «Tema e tamanho»: the island's colour theme, its style, its size (Normal / Compacto) and the text size.
struct ThemeAndSizeSection: View {
    @AppStorage(SettingsKey.islandTheme) private var themeName = IslandTheme.classico.rawValue
    @AppStorage(SettingsKey.islandGlass) private var glass = false
    @AppStorage(SettingsKey.islandDensity) private var density = IslandDensity.regular.rawValue
    @AppStorage(SettingsKey.islandTextPercent) private var textPercent = IslandTextScale.standard
    @AppStorage(SettingsKey.islandStyle) private var style = IslandStyle.camadas.rawValue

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
            Picker(selection: $style) {
                ForEach(IslandStyle.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
            } label: {
                Text("Estilo")
                Text(
                    IslandStyle(stored: style) == .bento
                        ? "Números grandes em cima e as listas por baixo." : "Cards em colunas, como os arrumaste em «Cards».")
            }
            .pickerStyle(.segmented)
            Picker(selection: $density) {
                ForEach(IslandDensity.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
            } label: {
                Text("Tamanho")
                Text("O Compacto mostra mais em menos espaço.")
            }
            .pickerStyle(.segmented)
            SliderRow(
                title: "Tamanho da letra", value: "\(Int(textPercent)) %", number: $textPercent, range: IslandTextScale.range,
                step: IslandTextScale.step)
            ToggleRow(
                "Liquid Glass",
                detail: IslandGlass.isAvailable
                    ? "O fundo da ilha fica em vidro. Desliga-se com «Reduzir transparência» do macOS."
                    : "Precisa do macOS 26 ou mais recente.", isOn: $glass
            )
            .disabled(!IslandGlass.isAvailable)
        }
    }
}
