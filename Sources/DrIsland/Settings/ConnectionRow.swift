import AppKit
import SwiftUI

/// The first thing on a source's page: whether it is working and, when it is not, what to do about it.
struct ConnectionRow: View {
    let state: ConnectionState
    @State private var copied = false

    var body: some View {
        LabeledContent("Estado") {
            HStack(spacing: 8) {
                switch state {
                case .checking:
                    ProgressView().controlSize(.small)
                    Text("A ligar…")
                case .ok(let text): label(text, "checkmark.circle.fill", .green)
                case .paused(let text): label(text, "pause.circle.fill", .secondary)
                case .problem(let text, let command):
                    label(text, "exclamationmark.triangle.fill", .orange)
                    if let command {
                        Button(copied ? "Copiado" : "Copiar «\(command)»") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(command, forType: .string)
                            copied = true
                        }
                        .help("Cola o comando no Terminal")
                    }
                }
            }
        }
        .onChange(of: state) { _, _ in copied = false }
    }

    private func label(_ text: String, _ symbol: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol).foregroundStyle(color).accessibilityHidden(true)
            Text(text).multilineTextAlignment(.trailing)
        }
    }
}
