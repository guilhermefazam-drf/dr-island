// Only with `-Xswiftc -DENABLE_PREVIEWS` (e.g. in Xcode): `#Preview` needs Xcode's SwiftUI macro plugin, which the
// Command Line Tools lack.
#if DEBUG && ENABLE_PREVIEWS
import SwiftUI
import DrIslandCore

/// Xcode canvas previews of the island with made-up data (`DemoData`), so a view can be tweaked without building and
/// launching the app: open `Package.swift` in Xcode, pick the DrIsland scheme and this file (or any block's file)
/// shows the canvas. Settings are only set in the volatile argument domain, as with `DR_ISLAND_DEMO`.
private struct IslandPreview: View {
    var collapsed = false
    @State private var state = IslandState()
    @State private var stores = Stores()

    @MainActor private final class Stores {
        let usage = UsageStore(), prs = PullRequestStore(), jira = JiraStore(), music = MusicStore()
        let cost = CostStore(), focus = FocusStore(), management = ManagementStore()

        init() {
            Settings.registerDefaults()
            DemoData.applySettings()
            usage.loadDemo(); prs.loadDemo(); jira.loadDemo(); music.loadDemo(); cost.loadDemo()
        }
    }

    private let metrics = NotchMetrics(width: 184, height: 32, hasNotch: true)

    var body: some View {
        IslandView(
            metrics: metrics, expandedSize: IslandLayout.panelSize(metrics, screenWidth: 1440), state: state, store: stores.usage,
            prStore: stores.prs, jiraStore: stores.jira, musicStore: stores.music, costStore: stores.cost,
            focusStore: stores.focus, managementStore: stores.management, openSettings: {}, screenHeight: 1117
        )
        .frame(
            width: IslandLayout.panelSize(metrics, screenWidth: 1440).width,
            height: IslandLayout.panelSize(metrics, screenWidth: 1440).height
        )
        .background(Color(white: 0.35))
        .task {
            // The island opens the way it does on hover: its content only shows after the open animation starts.
            state.splashPending = false
            if !collapsed { state.expanded = true }
        }
    }
}

#Preview("Ilha aberta") { IslandPreview() }
#Preview("Ilha fechada") { IslandPreview(collapsed: true) }
#endif
