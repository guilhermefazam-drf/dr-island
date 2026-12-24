import AppKit
import DrIslandCore
import SwiftUI

/// What the island recorded: the last 30 days, or one day with its events per hour and a few numbers.
struct ActivityPage: View {
    /// The period that lists everything kept; any other value is how many days back.
    static let wholeHistory = -1
    private static let daysOffered = 7

    @AppStorage(SettingsKey.activityPeriod) private var period = ActivityPage.wholeHistory
    @AppStorage(SettingsKey.alertHistory) private var json = "[]"
    @AppStorage(SettingsKey.historySyncMode) private var modeRaw = HistorySyncMode.gist.rawValue
    @Environment(\.colorScheme) private var colorScheme
    @State private var source: AlertEntry.Source?
    @State private var confirmClear = false

    private var calendar: Calendar { .current }
    private var mode: HistorySyncMode { HistorySyncMode(rawValue: modeRaw) ?? .gist }

    var body: some View {
        let recorded = AlertLog.decode(json)
        let entries = recorded.filter { source == nil || $0.source == source }
        Form {
            Section {
                Picker("Período", selection: $period) {
                    Text("Últimos 30 dias").tag(Self.wholeHistory)
                    ForEach(0..<Self.daysOffered, id: \.self) { Text(label(daysBack: $0)).tag($0) }
                }
                Picker("Origem", selection: $source) {
                    Text("Tudo").tag(AlertEntry.Source?.none)
                    ForEach(AlertEntry.Source.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
            } footer: {
                SectionNote("Inclui os avisos que chegaram em silêncio. A app guarda até 300.")
            }
            if period == Self.wholeHistory { history(entries) } else { day(entries) }
            if !recorded.isEmpty {
                Section {
                    Button("Limpar histórico…", role: .destructive) { confirmClear = true }
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Apagar todo o histórico de avisos?", isPresented: $confirmClear) {
            Button("Apagar", role: .destructive) {
                // The clear date travels with the backup, so the other Macs and the backup drop these entries too.
                UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: SettingsKey.historyClearedAt)
                json = "[]"
                NotificationCenter.default.post(name: .alertHistoryChanged, object: nil)
            }
        } message: {
            Text(
                mode == .local
                    ? "Não há cópia de segurança: não dá para recuperar."
                    : "Também é apagado da cópia de segurança (\(mode.title)) e dos outros Macs.")
        }
    }

    @ViewBuilder private func history(_ entries: [AlertEntry]) -> some View {
        let groups = AlertLog.groupedByDay(entries)
        if groups.isEmpty {
            Section { Text("Ainda não há avisos.").foregroundStyle(.secondary) }
        }
        ForEach(groups, id: \.day) { group in
            Section(title(of: group.day)) {
                ForEach(group.entries) { row($0) }
            }
        }
    }

    @ViewBuilder private func day(_ all: [AlertEntry]) -> some View {
        let isToday = period == 0
        let day = calendar.date(byAdding: .day, value: -period, to: calendar.startOfDay(for: Date())) ?? Date()
        let hour = calendar.component(.hour, from: Date())
        let entries = DayBriefing.timeline(all, now: day)
        let counts = DayBriefing.hourly(all, day: day)
        Section("Eventos por hora") {
            HourlyColumnChart(
                counts: counts, range: DayBriefing.hourRange(counts, endHour: isToday ? hour : 23), nowHour: isToday ? hour : nil,
                height: 150, labelStride: 2
            )
            // Settings follow the system appearance, not the island's theme.
            .environment(\.islandPalette, (colorScheme == .dark ? IslandTheme.classico.palette : IslandPalette.settingsLight))
            .padding(.vertical, 6)
            .overlay { if entries.isEmpty { Text("Sem eventos neste dia").foregroundStyle(.secondary).padding(.bottom, 16) } }
        }
        if !entries.isEmpty {
            Section("Em números") {
                LabeledContent("Eventos", value: "\(entries.count)")
                LabeledContent("Por origem", value: DayBriefing.summary(entries))
                if let peak = DayBriefing.peakHour(counts) {
                    LabeledContent(
                        "Hora mais ativa", value: "\(Self.twoDigits(peak))h–\(Self.twoDigits((peak + 1) % 24))h · \(counts[peak])")
                }
                if let first = entries.first, let last = entries.last {
                    LabeledContent("Primeiro evento", value: first.date.formatted(date: .omitted, time: .shortened))
                    LabeledContent("Último evento", value: last.date.formatted(date: .omitted, time: .shortened))
                }
            }
            Section("Todos os eventos") {
                ForEach(entries) { row($0) }
            }
        }
    }

    /// "07", "13": hours on the clock.
    private static func twoDigits(_ hour: Int) -> String { hour.formatted(.number.precision(.integerLength(2))) }

    private func label(daysBack: Int) -> String {
        title(of: calendar.date(byAdding: .day, value: -daysBack, to: Date()) ?? Date())
    }

    private func title(of day: Date) -> String {
        if calendar.isDateInToday(day) { return "Hoje" }
        if calendar.isDateInYesterday(day) { return "Ontem" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    private func row(_ entry: AlertEntry) -> some View {
        HStack(spacing: 10) {
            Circle().fill(entry.tone.color).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.displayMessage)
                Text("\(entry.source.title) · \(entry.date.formatted(date: .omitted, time: .shortened))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let url = entry.destination { Button("Abrir") { NSWorkspace.shared.open(url) } }
        }
    }
}
