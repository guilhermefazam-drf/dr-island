import AppKit
import DrIslandCore

/// What clicking a setup or error message in the island does: open the settings page that fixes it, or copy the
/// terminal command it asks for.
enum NoteAction: Equatable {
    case settings(SettingsPage)
    case copy(String)

    /// The tooltip, saying what the click will do.
    var hint: String {
        switch self {
        case .settings(let page): return "Abrir Definições → \(page.title)"
        case .copy(let command): return "Copiar «\(command)»"
        }
    }

    @MainActor func perform() {
        switch self {
        case .settings(let page): SettingsPage.open(page)
        case .copy(let command):
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(command, forType: .string)
        }
    }
}

extension SettingsPage {
    /// Opens the settings window on `page`, whether or not it is already open.
    @MainActor static func open(_ page: SettingsPage) {
        UserDefaults.standard.set(page.rawValue, forKey: pendingKey)   // read when the window is created
        NotificationCenter.default.post(name: .openSettingsWindow, object: nil)
        NotificationCenter.default.post(name: .showSettingsPage, object: page.rawValue)   // and when it already exists
    }
}
