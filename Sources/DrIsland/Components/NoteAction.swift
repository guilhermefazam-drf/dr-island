import AppKit
import DrIslandCore

/// What clicking a setup or error message in the island does: open the settings page that fixes it, or copy the
/// terminal command it asks for.
enum NoteAction: Equatable {
    case settings(SettingsPage)
    case errorLog
    case copy(String)

    /// The tooltip, saying what the click will do.
    var hint: String {
        switch self {
        case .settings(let page): return "Abrir Definições → \(page.title)"
        case .errorLog: return "Abrir o registo de erros"
        case .copy(let command): return "Copiar «\(command)»"
        }
    }

    @MainActor func perform() {
        switch self {
        case .settings(let page): SettingsPage.open(page)
        case .errorLog: SettingsPage.openErrorLog()
        case .copy(let command):
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(command, forType: .string)
        }
    }
}
