import AppKit
import SwiftUI

/// «Acerca e diagnóstico» › «Registo de erros»: the error log, readable without leaving the app, plus the way out of a
/// stuck island.
struct ErrorLogSections: View {
    @State private var text = ""

    var body: some View {
        Section {
            HStack {
                Button("Atualizar", action: reload)
                Button("Copiar") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                }.disabled(text.isEmpty)
                Button("Mostrar no Finder") { NSWorkspace.shared.activateFileViewerSelecting([ErrorLog.fileURL]) }
                Button("Limpar", role: .destructive) {
                    ErrorLog.clear(); reload()
                }.disabled(text.isEmpty)
                Spacer()
                Button("Reiniciar a app") { ErrorLog.relaunch() }
            }
        } footer: {
            SectionNote("Falhas do Claude, do GitHub e do Jira, e momentos em que a app deixou de responder. Copia-o para pedir ajuda.")
        }
        .onAppear(perform: reload)
        Section("Últimas entradas") {
            if text.isEmpty {
                Text("Sem erros registados.").foregroundStyle(.secondary)
            } else {
                Text(text)
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func reload() { text = ErrorLog.tail() }
}
