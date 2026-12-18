import DrIslandCore
import SwiftUI

struct IslandView: View {
    let metrics: NotchMetrics
    let expandedSize: CGSize
    let state: IslandState
    let store: UsageStore
    let prStore: PullRequestStore
    let jiraStore: JiraStore
    let musicStore: MusicStore
    let costStore: CostStore
    let focusStore: FocusStore
    let managementStore: ManagementStore
    var openSettings: () -> Void
    /// Height of the screen this island is on: the columns never grow past half of it, they scroll instead.
    var screenHeight: CGFloat = 900
    /// Where the island was dragged on a screen without a notch; nil = the top centre, as on a notch.
    var placement: IslandPlacement? = nil
    /// Off-centre, the panel spans the screen: the bar's centre minus the panel's.
    var barOffset: CGFloat = 0
    /// On a side: the bar's centre, from the panel's top.
    var sideBarY: CGFloat = 0

    @State private var showContent = false
    /// The tooltip being shown (see `islandTip`).
    @State private var tips = IslandTipCenter()
    /// Decoded layout, alert history and shortcuts, reused until the stored JSON changes.
    @State private var cache = IslandViewCache()
    /// macOS «Reduzir movimento»: the island fades instead of growing or springing, and the decorative motion (comet,
    /// sweep, sparkles, confetti, dock magnification) is skipped. Pure opacity effects stay.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    /// Update animation on the ring: a highlight sweeping along it plus a glow pulse.
    @State private var sweep: CGFloat = 0
    @State private var sweepOpacity: Double = 0
    @State private var glow: Double = 0
    /// New Claude session: a comet laps the border (`newSessionLap` 0 → 1.3, the tail leaves last), the border lights up
    /// once it closes, and two sparkles pop beside the notch.
    @State private var newSessionLap: CGFloat = 0
    @State private var newSessionFlash: Double = 0
    @State private var newSessionSparkle: Double = 0
    /// The comet and the flash follow the mini island's outline when it announces the session.
    @State private var newSessionOnMini = false
    @AppStorage(SettingsKey.claudeNewSessionNotice) private var newSessionNotice = true
    /// Stays true for a minimum time after a refresh starts, because the request itself is often too quick to notice.
    @State private var syncing = false
    /// Change alert on the ring: pulses in the colour of the loudest change.
    @State private var peekProgress: CGFloat = 0
    @State private var peekContent: Double = 0
    /// Only below 1 with Reduce Motion, where the mini island fades instead of growing out of the notch.
    @State private var peekOpacity: Double = 1
    @State private var peekItems: [PRChange] = []  // kept while the mini island folds back, so it does not go blank
    @State private var confettiTick = 0
    /// One review approved one of my PRs: a green comet laps the mini island and the approvers' avatars slide out beside it.
    @State private var approvalTick = 0
    @State private var approvalNames: [String] = []
    @AppStorage(SettingsKey.alertConfetti) private var alertConfetti = true
    /// The pulse follows the mini island when that alert is on, otherwise the notch ring.
    @State private var alertOnMini = false
    @AppStorage(SettingsKey.showCost) private var showCostLine = false
    @AppStorage(SettingsKey.costEnabled) private var costEnabled = true
    private var showCost: Bool { showCostLine && costEnabled }
    @AppStorage(SettingsKey.showFocus) private var showFocus = false
    @AppStorage(SettingsKey.claudeGauge) private var claudeGauge = "bar"
    @AppStorage(SettingsKey.alertHistory) private var historyJSON = "[]"
    @AppStorage(SettingsKey.showAlertsBlock) private var showAlertsBlock = true
    @AppStorage(SettingsKey.showTimeline) private var showTimeline = true
    @AppStorage(SettingsKey.briefingActive) private var briefingActive = false
    @AppStorage(SettingsKey.briefingSince) private var briefingSince = 0.0
    private var gaugeIsRing: Bool { claudeGauge == "ring" }
    @AppStorage(SettingsKey.islandLayout) private var layoutJSON = IslandLayoutConfig.vertical.encoded()
    @AppStorage(SettingsKey.showHistory) private var showHistory = false
    @AppStorage(SettingsKey.showSprint) private var showSprint = true
    @AppStorage(SettingsKey.showManagement) private var showManagement = true
    @AppStorage(SettingsKey.jiraBacklogEnabled) private var showBacklog = true
    @AppStorage(SettingsKey.shortcuts) private var shortcutsJSON = "[]"
    @AppStorage(SettingsKey.showForecast) private var showForecast = true
    @AppStorage(SettingsKey.alertBanner) private var alertBanner = false
    @State private var alertOpacity: Double = 0
    @State private var alertTone: PRChange.Tone = .info
    private var alertColor: Color { alertTone.color(in: notchPalette) }
    /// Silhouette progress (0 = notch, 1 = expanded); width and height are staged separately per effect.
    @State private var widthProgress: CGFloat = 0
    @State private var heightProgress: CGFloat = 0

    @AppStorage(SettingsKey.animSpeed) private var animSpeed = Settings.defaultAnimSpeed
    @AppStorage(SettingsKey.animBounce) private var animBounce = Settings.defaultAnimBounce
    @AppStorage(SettingsKey.animEffect) private var effectName = IslandEffect.default.rawValue
    @AppStorage(SettingsKey.alertPulse) private var alertPulse = true
    @AppStorage(SettingsKey.claudeUpdateAnimation) private var updateAnimation = true
    @AppStorage(SettingsKey.claudeNewSessionAnimation) private var newSessionAnimation = true
    @AppStorage(SettingsKey.alertDot) private var alertDot = true
    @AppStorage(SettingsKey.alertRow) private var alertRow = true
    @AppStorage(SettingsKey.githubIncludeReviewRequests) private var includeReviews = true
    @AppStorage(SettingsKey.showBorder) private var showBorder = true
    @AppStorage(SettingsKey.borderThickness) private var thickness = 3.0
    @AppStorage(SettingsKey.amberThreshold) private var amber = 60.0
    @AppStorage(SettingsKey.redThreshold) private var red = 85.0
    @AppStorage(SettingsKey.showWeekly) private var showWeekly = true
    @AppStorage(SettingsKey.jiraRowTemplate) private var jiraRowTemplate = JiraRowTemplate.complete.rawValue
    @AppStorage(SettingsKey.jiraRowCustom) private var jiraRowCustom = JiraRowTemplate.complete.options?.encoded ?? ""
    @AppStorage(SettingsKey.jiraSort) private var jiraSortRaw = JiraTaskSort.priority.rawValue
    @AppStorage(SettingsKey.jiraSprintGoalFirst) private var jiraSprintGoalFirst = true
    /// The Jira and Sprint cards' order (Settings → Jira); the Backlog keeps the board's.
    private func ordered(_ tasks: [JiraTask]) -> [JiraTask] {
        JiraOrder.sorted(tasks, by: JiraTaskSort(stored: jiraSortRaw), sprintGoalFirst: jiraSprintGoalFirst)
    }
    private func sprintOrdered(_ tasks: [JiraTask]) -> [JiraTask] {
        JiraOrder.sprintSorted(tasks, me: jiraStore.myName, by: JiraTaskSort(stored: jiraSortRaw), sprintGoalFirst: jiraSprintGoalFirst)
    }
    /// What the Jira and Sprint cards' rows show (Settings → Jira); the Backlog keeps `.standard`.
    private var jiraRowOptions: JiraRowOptions { Settings.jiraRowOptions(template: jiraRowTemplate, custom: jiraRowCustom) }

    private let network = NetworkMonitor.shared
    /// No network path, or the usage endpoint can't be reached: every number shown is stale.
    private var isOffline: Bool { !network.isOnline || store.status == .offline }

    private let notchCornerRadius: CGFloat = 10

    /// The screen edge the island hangs from (only off-centre can it be the bottom).
    private var anchor: IslandAnchor { isSide ? .side : placement?.edge == .bottom ? .bottom : .top }
    private var floats: Bool { anchor == .bottom }

    var body: some View {
        ZStack(alignment: .top) {
            if isSide {
                sideLayers
            } else {
                // At the bottom everything below is drawn mirrored, so it grows upwards; text is turned back with
                // `islandUpright()`. It floats `bottomGap` above the panel's edge, which has the Dock right under it.
                ZStack(alignment: .top) {
                    Color.clear
                    // Everything drawn around the pill follows the bar when the island was dragged off-centre.
                    ZStack(alignment: .top) {
                        island
                            .offset(x: stripShift * min(max(widthProgress, 0), 1))
                        ring
                        miniIsland
                        // After the mini island: folded away it is a black pill the size of the bar, which would cover it.
                        islandBar
                        ConfettiBurst(tick: confettiTick)
                            .offset(y: metrics.height + 8)
                            .allowsHitTesting(false)
                        alertRing
                        attentionDot
                        newsDot
                        newSessionSparkles
                        syncIndicator
                        openNotice
                    }
                    .modifier(LiquidEffect(angle: state.liquidAngle, amount: state.liquidAmount, centreY: metrics.height / 2))
                    .offset(x: barOffset, y: floats ? IslandPlacement.bottomGap : 0)
                }
                .frame(width: expandedSize.width, height: expandedSize.height, alignment: .top)
                .scaleEffect(x: 1, y: floats ? -1 : 1)
            }
            IslandTipLayer(tips: tips, state: state, expandedSize: expandedSize)
        }
        .environment(\.islandAnchor, anchor)
        .frame(width: expandedSize.width, height: expandedSize.height, alignment: .top)
        .coordinateSpace(.named(islandRootSpace))
        .environment(tips)
        .environment(\.islandPalette, islandPalette)
        .environment(\.islandMetrics, islandMetrics)
        .environment(\.linkedPullRequests, LinkedPullRequests.index(prStore.snapshot.authored + prStore.snapshot.reviewRequested))
        .animation(.easeOut(duration: 0.2), value: state.expanded)
        .animation(.easeInOut(duration: 0.2), value: syncing)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: prStore.unseen.isEmpty)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: state.openNotice.isEmpty)
        .onChange(of: anyRefreshing) { _, refreshing in
            guard refreshing else { return }
            syncing = true
            Task {
                try? await Task.sleep(for: .seconds(1)); syncing = false
            }
        }
        .onChange(of: state.peek) { old, items in
            if items.isEmpty {
                newSessionOnMini = false
                if peekItems.contains(where: { $0.kind == .splash }) { state.splashPending = false }
                if reduceMotion {
                    withAnimation(.easeIn(duration: 0.2)) {
                        peekContent = 0; peekOpacity = 0
                    } completion: {
                        if state.peek.isEmpty { peekProgress = 0 }
                    }
                    return
                }
                withAnimation(.easeIn(duration: 0.12 / speed)) { peekContent = 0 }
                withAnimation(.spring(response: 0.34 / speed, dampingFraction: 0.9)) { peekProgress = 0 }
            } else {
                peekItems = items
                if reduceMotion {
                    // Already full size, so it only fades in.
                    withTransaction(Transaction(animation: nil)) { peekProgress = 1 }
                    withAnimation(.easeOut(duration: 0.2)) {
                        peekContent = 1; peekOpacity = 1
                    }
                    return
                }
                peekOpacity = 1
                // A PR approved (or merged) gets a little party over the mini island, once: only an alert that was not
                // already showing starts it, so others joining the list do not set it off again.
                if alertConfetti,
                    items.contains(where: { item in (item.kind == .approved || item.kind == .merged) && !old.contains { $0.id == item.id } }
                    )
                {
                    confettiTick += 1
                }
                // A single review approving gets its own, smaller celebration, unless the party above is already on.
                else if alertConfetti {
                    let approvals = items.filter { item in item.kind == .reviewApproved && !old.contains { $0.id == item.id } }
                    if !approvals.isEmpty {
                        approvalNames = approvals.flatMap { $0.title.components(separatedBy: ", ") }
                        approvalTick += 1
                    }
                }
                withAnimation(.spring(response: 0.42 / speed, dampingFraction: min(openDamping + 0.05, 0.9))) { peekProgress = 1 }
                withAnimation(.easeOut(duration: 0.25).delay(0.1 / speed)) { peekContent = 1 }
            }
        }
        .onChange(of: state.page) { _, page in if page == .management { managementStore.refreshIfNeeded() } }
        .onChange(of: showManagement) { _, shown in if !shown { state.go(to: .overview) } }
        .onChange(of: prStore.alertTick) { _, _ in playAlertPulse() }
        .onChange(of: store.updateTick) { _, _ in if updateAnimation { playUpdateAnimation() } }
        .onChange(of: store.newSessionTick) { _, _ in
            newSessionOnMini = alertBanner && newSessionNotice
            if newSessionAnimation { playNewSessionAnimation() }
        }
        .onChange(of: isSide ? sideCardHeight : contentHeight, initial: true) { _, height in state.visibleHeight = height }
        .onChange(of: max(overviewHeight, showManagement ? managementHeight : 0), initial: true) { _, height in state.hitHeight = height }
        .onChange(of: isSide ? sideCardWidth : layoutWidth, initial: true) { _, width in state.visibleWidth = width }
        .onChange(of: barOffset + stripShift, initial: true) { _, offset in state.visibleOffset = offset }
        .onChange(of: state.expanded) { _, expanded in
            if !expanded { tips.tip = nil }
            let motion = motion(opening: expanded)
            withAnimation(motion.width) { widthProgress = expanded ? 1 : 0 }
            withAnimation(motion.height) { heightProgress = expanded ? 1 : 0 }
            if expanded {
                chooseTabsOnOpen()
                // The content "arrives" slightly after the bubble starts growing, then settles with a spring.
                Task {
                    try? await Task.sleep(for: .seconds(motion.contentDelay))
                    guard state.expanded else { return }
                    withAnimation(
                        reduceMotion
                            ? .easeOut(duration: 0.2) : .spring(response: 0.46 / speed, dampingFraction: min(openDamping + 0.1, 0.95))
                    ) { showContent = true }
                }
            } else {
                withAnimation(.easeIn(duration: 0.12 / speed)) { showContent = false }
                // Closing after being opened means the user has seen what changed.
                if !state.isPreview { prStore.markSeen() }
            }
        }
    }

    // MARK: Pull requests

    private func prRows(for list: PRList) -> [PRRow] {
        if list == .review && !includeReviews { return [] }
        let all = list == .authored ? prStore.snapshot.authored : prStore.snapshot.reviewRequested
        let items = PullRequestOrder.mergeLast(all)
        if !items.isEmpty {
            let expanded = list == .authored ? state.showAllPRs : state.showAllReviews
            let limit = expanded ? IslandLayout.expandedRowLimit : IslandLayout.maxPullRequestRows
            var rows = items.prefix(limit).map(PRRow.pr)
            if items.count > limit { rows.append(expanded ? .overflow(items.count - limit) : .more(items.count - limit)) }
            if expanded && items.count > IslandLayout.maxPullRequestRows { rows.append(.less) }
            return rows
        }
        // Setup problems are reported once, in the first block.
        switch prStore.status {
        case .disabled: return []
        case .loading: return list == .authored ? [.message("A carregar…")] : []
        case .ok: return [.message(list == .authored ? "Sem PRs abertos" : "Sem reviews pendentes")]
        case .notInstalled: return list == .authored ? [.message("gh não encontrado — brew install gh", .copy("brew install gh"))] : []
        case .notAuthenticated: return list == .authored ? [.message("Corre «gh auth login» no terminal", .copy("gh auth login"))] : []
        case .error(let message): return list == .authored ? [.message(message, .settings(.github))] : []
        }
    }

    /// The unseen changes that tag their PR or task row (none with row alerts off).
    private var rowChanges: [PRChange] { alertRow ? prStore.unseen : [] }

    private func setShowAll(_ list: PRList, _ value: Bool) {
        switch list {
        case .authored: state.showAllPRs = value
        case .review: state.showAllReviews = value
        }
    }

    /// Approvals of tasks in a shown sprint go in the sprint card; the others stay in the Jira card.
    private var sprintApprovals: [JiraTask] {
        guard showSprint else { return [] }
        let shown = Set(jiraStore.sprints.compactMap(\.id))
        return pendingApprovals.filter { !shown.isDisjoint(with: $0.sprintIDs) }
    }

    /// Approvals still waiting on the user: a blocked task was already approved and only waits on something else.
    private var pendingApprovals: [JiraTask] { jiraStore.approvals.filter { !$0.isBlocked } }

    /// Blocked tasks the user approves: listed with their own blocked tasks instead of under «Aprovações».
    private var blockedApprovals: [JiraTask] {
        Settings.jiraApproverEnabled ? jiraStore.approvals.filter(\.isBlocked) : []
    }

    /// Sprints the sprint card shows; their approvals (blocked or not) go there rather than in the Jira card.
    private var shownSprintIDs: Set<Int> { showSprint ? Set(jiraStore.sprints.compactMap(\.id)) : [] }

    /// `extra` after `tasks`, without the ones already there.
    private func merged(_ tasks: [JiraTask], _ extra: [JiraTask]) -> [JiraTask] {
        let keys = Set(tasks.map(\.key))
        return tasks + extra.filter { !keys.contains($0.key) }
    }

    private var approvalRows: [JiraRow] {
        guard Settings.jiraApproverEnabled else { return [] }
        let tasks = pendingApprovals.filter { !sprintApprovals.contains($0) }
        if !tasks.isEmpty { return jiraTaskRows(ordered(tasks), expanded: state.showAllApprovals) }
        if !pendingApprovals.isEmpty { return [] }
        switch jiraStore.status {
        case .ok: return [.message(jiraStore.approvalsFailed ? "Jira: JQL das aprovações inválido" : "Sem aprovações pendentes")]
        default: return jiraRows(for: [], expanded: false)
        }
    }

    private func jiraTaskRows(_ tasks: [JiraTask], expanded: Bool) -> [JiraRow] {
        let limit = expanded ? IslandLayout.expandedRowLimit : IslandLayout.maxJiraRows
        var rows = tasks.prefix(limit).map(JiraRow.task)
        if tasks.count > limit { rows.append(expanded ? .overflow(tasks.count - limit) : .more(tasks.count - limit)) }
        if expanded && tasks.count > IslandLayout.maxJiraRows { rows.append(.less) }
        return rows
    }

    /// What the sprint card lists for one active sprint (a director may have several, one per stream).
    private struct SprintSection: Identifiable {
        let sprint: SprintInfo
        /// Blocked tasks (the user's and those they approve), in their own red list above the others.
        let blockedRows: [JiraRow]
        let rows: [JiraRow]
        let approvalRows: [JiraRow]
        /// Real totals, not the visible rows (those stop at the row limit, with «+N mais»). `mineCount` includes the
        /// user's blocked tasks; `openCount` does not.
        let mineCount: Int
        let openCount: Int
        let blockedCount: Int
        let approvalCount: Int
        var id: Int { sprint.id ?? sprint.name.hashValue }
    }

    private var sprintSections: [SprintSection] {
        jiraStore.sprints.map { sprint in
            let key = sprint.id.map(String.init) ?? sprint.name
            // finished ones leave the card
            let mine = jiraStore.sprintTasks.filter { $0.category != .done && $0.sprintIDs.contains(sprint.id ?? -1) }
            let blocked = merged(mine.filter(\.isBlocked), blockedApprovals.filter { $0.sprintIDs.contains(sprint.id ?? -1) })
            let open = mine.filter { !$0.isBlocked }
            let rows =
                mine.isEmpty && blocked.isEmpty
                ? [JiraRow.message("Sem tasks tuas nesta sprint")]
                : jiraTaskRows(sprintOrdered(open), expanded: state.expandedSprintLists.contains("t" + key))
            let approvals = pendingApprovals.filter { $0.sprintIDs.contains(sprint.id ?? -1) }
            return SprintSection(
                sprint: sprint,
                blockedRows: jiraTaskRows(sprintOrdered(blocked), expanded: state.expandedSprintLists.contains("b" + key)),
                rows: rows,
                approvalRows: Settings.jiraApproverEnabled
                    ? jiraTaskRows(ordered(approvals), expanded: state.expandedSprintLists.contains("a" + key)) : [],
                mineCount: mine.count, openCount: open.count, blockedCount: blocked.count,
                approvalCount: Settings.jiraApproverEnabled ? approvals.count : 0)
        }
    }

    /// With no sprint to list: why ("A carregar…", "Sem sprint ativa", an error).
    private var sprintEmptyRows: [JiraRow] {
        jiraStore.status == .ok ? [.message("Sem sprint ativa")] : jiraRows(for: [], expanded: false)
    }

    private func setSprintList(_ id: String, _ value: Bool) {
        if value { state.expandedSprintLists.insert(id) } else { state.expandedSprintLists.remove(id) }
    }

    private var backlogGroups: [BacklogBlock.Group] {
        jiraStore.backlog.map { group in
            BacklogBlock.Group(
                id: group.id, title: "\(group.title) · \(group.tasks.count)",
                rows: jiraTaskRows(group.tasks, expanded: state.expandedBacklog.contains(group.id)))
        }
    }

    private var backlogMessage: String? {
        guard jiraStore.backlog.isEmpty else { return nil }
        guard jiraStore.status == .ok else {
            return jiraRows(for: [], expanded: false).first.flatMap { if case .message(let text, _) = $0 { text } else { nil } }
        }
        if jiraStore.backlogFailed { return "Jira: JQL do backlog inválido" }
        if Settings.jiraBacklogJQL(guessedProject: Backlog.guessProject(from: jiraStore.tasks.map(\.key))) == nil {
            return "Indica o projeto do backlog nas Definições"
        }
        return "Backlog vazio"
    }

    private func setShowAllBacklog(_ id: String, _ value: Bool) {
        if value { state.expandedBacklog.insert(id) } else { state.expandedBacklog.remove(id) }
    }

    /// The user's blocked tasks, listed apart in red at the top of the Jira card.
    private var jiraBlockedTasks: [JiraTask] {
        merged(jiraStore.tasks.filter(\.isBlocked), blockedApprovals.filter { shownSprintIDs.isDisjoint(with: $0.sprintIDs) })
    }

    private var jiraBlockedRows: [JiraRow] { jiraTaskRows(ordered(jiraBlockedTasks), expanded: state.showAllBlocked) }

    /// The tasks that are not blocked (or why there are none); nothing when every task is blocked.
    private var jiraRows: [JiraRow] {
        let open = jiraStore.tasks.filter { !$0.isBlocked }
        if open.isEmpty && !jiraBlockedTasks.isEmpty { return [] }
        return jiraRows(for: open, expanded: state.showAllJira)
    }

    /// Everything the Jira card's «Tasks» list shows, blocked ones included.
    private var jiraTaskRowCount: Int { jiraBlockedRows.count + jiraRows.count }

    private func jiraRows(for tasks: [JiraTask], expanded: Bool) -> [JiraRow] {
        if !tasks.isEmpty { return jiraTaskRows(ordered(tasks), expanded: expanded) }
        switch jiraStore.status {
        case .disabled: return []
        case .loading: return [.message("A carregar…")]
        case .ok: return [.message("Sem tasks por fazer")]
        case .notConfigured: return [.message("Configura o Jira nas Definições", .settings(.jira))]
        case .unauthorized: return [.message("Credenciais do Jira inválidas", .settings(.jira))]
        case .invalidSite: return [.message("URL do Jira inválido (usa https)", .settings(.jira))]
        case .offline: return [.message("Sem ligação ao Jira")]
        case .rateLimited: return [.message("Jira: limite de pedidos — a aguardar")]
        case .error(let code): return [.message("Jira: erro HTTP \(code)", .settings(.log))]
        }
    }

    /// Pinned apps that still exist on disk (an uninstalled app just disappears from the row).
    private var shortcuts: [DevShortcut] {
        cache.shortcuts.value(for: shortcutsJSON) { ShortcutList.decode($0).filter { FileManager.default.fileExists(atPath: $0.appPath) } }
    }

    // MARK: Tabs (Git and Jira cards)

    /// Tabs on the Git card only when there are reviews to show and both lists have something.
    private var gitTabs: [TwoListTab] {
        TabChoice.tabs(
            firstCount: prRows(for: .authored).count, secondCount: includeReviews ? prStore.snapshot.reviewRequested.count : 0,
            secondEnabled: includeReviews)
    }

    /// The list the Git card shows: the chosen tab, or the only list with something.
    private var gitList: PRList {
        if gitTabs.isEmpty { return prRows(for: .authored).isEmpty ? .review : .authored }
        return state.gitTab == .first ? .authored : .review
    }

    private func prCount(_ list: PRList) -> Int {
        list == .authored ? prStore.snapshot.authored.count : prStore.snapshot.reviewRequested.count
    }

    private func prChanges(_ list: PRList) -> [PRChange] {
        let ids = Set((list == .authored ? prStore.snapshot.authored : prStore.snapshot.reviewRequested).map(\.id))
        return rowChanges.filter { ids.contains($0.prID) }
    }

    private var outOfSprintApprovals: [JiraTask] {
        Settings.jiraApproverEnabled ? pendingApprovals.filter { !sprintApprovals.contains($0) } : []
    }

    private var approvalCount: Int { outOfSprintApprovals.count }

    private var jiraTabs: [TwoListTab] {
        TabChoice.tabs(firstCount: jiraTaskRowCount, secondCount: approvalCount, secondEnabled: Settings.jiraApproverEnabled)
    }

    /// The Jira card shows the approvals when that tab is chosen, or when they are its only content.
    private var jiraShowsApprovals: Bool {
        jiraTabs.isEmpty ? jiraTaskRowCount == 0 : state.jiraTab == .second
    }

    private func jiraChanges(_ tasks: [JiraTask]) -> [PRChange] {
        let ids = Set(tasks.map { "jira-" + $0.key })
        return rowChanges.filter { ids.contains($0.prID) }
    }

    /// The dot on a tab: the loudest unseen change among its rows.
    private func badge(_ changes: [PRChange]) -> Color? {
        changes.map(\.tone).max().map { $0.color(in: islandPalette) }
    }

    /// Opening the island turns a card to the tab that has news when the open one has none.
    private func chooseTabsOnOpen() {
        if !gitTabs.isEmpty {
            state.gitTab = TabChoice.onOpen(
                current: state.gitTab, firstUnseen: prChanges(.authored).count, secondUnseen: prChanges(.review).count,
                firstItems: prCount(.authored), secondItems: prCount(.review))
        }
        if !jiraTabs.isEmpty {
            state.jiraTab = TabChoice.onOpen(
                current: state.jiraTab, firstUnseen: jiraChanges(jiraStore.tasks).count,
                secondUnseen: jiraChanges(outOfSprintApprovals).count,
                firstItems: jiraStore.tasks.count, secondItems: approvalCount)
        }
    }

    // MARK: Bento (numbers on top, events strip, music in the dock)

    /// Music goes into the dock in Bento, when something is playing.
    private var dockMusic: MusicStore? { isBento && musicStore.nowPlaying != nil ? musicStore : nil }

    private var kpiModels: [KPITile.Model] { kpiModels(now: Date()) }

    /// Every number stays in place: one with nothing to show (source off, not read yet, nothing there) shows its empty
    /// state instead of leaving a gap that moves the others.
    private var kpiAvailable: Set<BentoLayout.KPI> { Set(BentoLayout.KPI.allCases) }

    /// A number with nothing to show: a dash, why, an empty bar, and (for a source that is off) a click to its settings.
    private func emptyKPI(
        _ kpi: BentoLayout.KPI, title: String, icon: String, source: IslandBlock, detail: String,
        settings: SettingsPage? = nil
    ) -> KPITile.Model {
        .init(
            id: kpi.rawValue, title: title, icon: icon, source: source, value: "—", detail: detail,
            gauge: .bar(0, Color(islandPalette.neutral)), tip: settings.map { _ in "Abrir as Definições" },
            action: settings.map { page in { openSettingsPage(page) } })
    }

    /// Why a Jira number has nothing: off, not configured, not read yet or failed.
    private var jiraEmptyReason: (detail: String, settings: SettingsPage?) {
        switch jiraStore.status {
        case .disabled: ("Jira desligado", .jira)
        case .notConfigured: ("Jira por configurar", .jira)
        case .unauthorized, .invalidSite: ("credenciais inválidas", .jira)
        case .loading: ("a carregar…", nil)
        default: ("sem leitura", nil)
        }
    }

    private func kpiModels(now: Date) -> [KPITile.Model] {
        BentoLayout.kpis(columns: layout.columnCount, available: kpiAvailable, order: layout.kpiOrder).map { kpiModel($0, now: now) }
    }

    /// The numbers the «Editar» mode lets the user order: every one shown at this column count, even if its source is off.
    private var editableKPIs: [BentoLayout.KPI] {
        isBento ? BentoLayout.kpis(columns: layout.columnCount, available: Set(BentoLayout.KPI.allCases), order: layout.kpiOrder) : []
    }

    private func kpiModel(_ kpi: BentoLayout.KPI, now: Date) -> KPITile.Model {
        let p = islandPalette
        switch kpi {
        case .claude:
            guard store.hasValue else {
                return emptyKPI(
                    kpi, title: "Claude", icon: "sparkle", source: .claude,
                    detail: "sem leitura", settings: .claude)
            }
            let fraction = store.sessionFraction
            let colour = Brand.color(forFraction: fraction, amber: amber, red: red, palette: p)
            let reset =
                store.sessionResetsAt.map { "reinicia em " + SprintInfo.remainingLabel($0.timeIntervalSince(now)) } ?? "Sessão · 5 h"
            // The week sits beside the session, in its own threshold colour, when the reading has it.
            let week = store.weeklyFraction.map { weekly in
                KPITile.Aside(
                    label: "Semana", value: "\(Int((weekly * 100).rounded()))%",
                    color: Brand.color(forFraction: weekly, amber: amber, red: red, palette: p))
            }
            let weekTip = store.weeklyResetsAt.map { "Semana reinicia em " + SprintInfo.remainingLabel($0.timeIntervalSince(now)) }
            let tip = [statusMessage, showWeekly ? weekTip : nil].compactMap { $0 }.joined(separator: " · ")
            return .init(
                id: kpi.rawValue, title: "Claude", icon: "sparkle", source: .claude,
                value: (store.isEstimate ? "≈" : "") + "\(Int((fraction * 100).rounded()))", unit: "%",
                detail: store.hasValue ? reset : "sem leitura", gauge: .bar(fraction, colour), valueColor: colour,
                aside: showWeekly ? week : nil, tip: tip.isEmpty ? nil : tip)
        case .pullRequests:
            let hasPRs = !prStore.snapshot.authored.isEmpty || !prStore.snapshot.reviewRequested.isEmpty
            if prStore.status != .ok && !hasPRs {
                let (detail, page): (String, SettingsPage?) =
                    switch prStore.status {
                    case .disabled: ("GitHub desligado", .github)
                    case .notInstalled: ("gh não encontrado", .github)
                    case .notAuthenticated: ("faz login no gh", .github)
                    case .loading: ("a carregar…", nil)
                    default: ("sem leitura", nil)
                    }
                return emptyKPI(
                    kpi, title: "Pull requests", icon: "arrow.triangle.pull", source: .pullRequests, detail: detail, settings: page)
            }
            let mine = prStore.snapshot.authored.count
            let review = includeReviews ? prStore.snapshot.reviewRequested.count : 0
            return .init(
                id: kpi.rawValue, title: "Pull requests", icon: "arrow.triangle.pull", source: .pullRequests,
                value: "\(mine + review)", unit: "abertos",
                detail: mine + review == 0 ? "nenhum aberto" : "\(mine) teus · \(review) a rever",
                gauge: .stack([(Double(mine), Color(p.green)), (Double(review), Color(p.purple))]))
        case .sprint:
            guard showSprint else {
                return emptyKPI(kpi, title: "Sprint", icon: "flag", source: .sprint, detail: "sprint desligada", settings: .jira)
            }
            guard let section = sprintSections.first else {
                let reason = jiraStore.status == .ok ? (detail: "sem sprint ativa", settings: nil) : jiraEmptyReason
                return emptyKPI(kpi, title: "Sprint", icon: "flag", source: .sprint, detail: reason.detail, settings: reason.settings)
            }
            let sprint: SprintInfo? = section.sprint
            let calendar = Calendar.current
            let total =
                sprint.map {
                    max(
                        calendar.dateComponents([.day], from: calendar.startOfDay(for: $0.start), to: calendar.startOfDay(for: $0.end)).day
                            ?? 0, 1)
                } ?? 0
            let day =
                sprint.map {
                    min(
                        max(
                            (calendar.dateComponents([.day], from: calendar.startOfDay(for: $0.start), to: calendar.startOfDay(for: now))
                                .day ?? 0) + 1, 1), total)
                } ?? 0
            return .init(
                id: kpi.rawValue, title: sprint?.name ?? "Sprint", icon: "flag", source: .sprint,
                value: "\(day)", unit: "/ \(total) dias",
                detail: "\(section.mineCount) tuas · \(section.approvalCount) aprovações",
                gauge: .bar(sprint?.progress(now: now) ?? 0, Color(p.accent)),
                tip: sprint.map { SprintBar.tooltip($0) })
        case .focus:
            guard showFocus else {
                return emptyKPI(kpi, title: "Foco", icon: "timer", source: .focus, detail: "foco desligado", settings: .focus)
            }
            let timer = focusStore.timer, config = focusStore.config
            let remaining = Int(timer.remaining(now: now, config).rounded(.up))
            let total = config.roundsBeforeLongBreak
            let done = timer.phase == .longBreak ? total : timer.completedRounds % total
            let detail = timer.phase == .focus ? "ronda \(timer.completedRounds % total + 1) de \(total)" : timer.phase.title
            return .init(
                id: kpi.rawValue, title: "Foco", icon: "timer", source: .focus,
                value: String(format: "%d:%02d", remaining / 60, remaining % 60),
                detail: detail + (timer.isRunning ? "" : " · em pausa"),
                gauge: .dots(total: total, done: done, Color(p.green)),
                controls: [
                    .init(
                        symbol: timer.isRunning ? "pause.fill" : "play.fill", help: timer.isRunning ? "Pausar" : "Começar",
                        filled: true
                    ) { focusStore.toggle() },
                    .init(symbol: "arrow.counterclockwise", help: "Reiniciar esta fase", enabled: !timer.isStopped) {
                        focusStore.restart()
                    },
                    .init(symbol: "stop.fill", help: "Parar", enabled: !timer.isStopped) { focusStore.reset() },
                ])
        case .jira:
            if jiraStore.status != .ok && jiraStore.tasks.isEmpty {
                let reason = jiraEmptyReason
                return emptyKPI(kpi, title: "Jira", icon: "checklist", source: .jira, detail: reason.detail, settings: reason.settings)
            }
            let tasks = jiraStore.tasks.count
            return .init(
                id: kpi.rawValue, title: "Jira", icon: "checklist", source: .jira,
                value: "\(tasks)", unit: "tasks",
                detail: tasks == 0 && approvalCount == 0 ? "nada por fazer" : "\(approvalCount) aprovações")
        case .alerts:
            guard showAlertsBlock else {
                return emptyKPI(kpi, title: "Avisos", icon: "bell", source: .alerts, detail: "avisos desligados", settings: .content)
            }
            let today = todayCounts.reduce(0, +)
            let latest = recentAlerts.first.map { "último: " + AlertsBlock.relative($0.date, now: now) } ?? "sem avisos"
            return .init(
                id: kpi.rawValue, title: "Avisos", icon: "bell", source: .alerts,
                value: "\(today)", unit: "hoje", detail: latest, tip: "Ver o histórico", action: openHistory)
        }
    }

    private var kpiRows: Int { isStrip ? 0 : BentoLayout.kpiRows(count: isBento ? kpiModels.count : 0, columns: layout.columnCount) }
    private var kpiTileHeight: CGFloat { CGFloat(islandMetrics.card(Double(KPITile.contentHeight(islandMetrics)))) }

    /// The numbers' rows and the space under them.
    private var kpiExtra: CGFloat {
        let rows = CGFloat(kpiRows)
        guard rows > 0 else { return 0 }
        return rows * kpiTileHeight + (rows - 1) * CGFloat(islandMetrics.cardGap) + CGFloat(islandMetrics.sectionSpacing)
    }

    /// The events strip (Bento, under three columns; with three the alerts are a column card).
    private var showsEventStrip: Bool {
        isBento && layout.columnCount < 3 && showAlertsBlock && !recentAlerts.isEmpty && !briefingActive
    }
    private var eventSlots: Int { layout.columnCount <= 1 && !isStrip ? 2 : 4 }
    private var stripExtra: CGFloat {
        showsEventStrip
            ? CGFloat(islandMetrics.sectionSpacing) + CGFloat(islandMetrics.card(Double(BentoEventStrip.contentHeight(islandMetrics)))) : 0
    }

    @ViewBuilder private var kpiGrid: some View {
        let running = focusStore.timer.isRunning
        TimelineView(.animation(minimumInterval: running ? 1 : 30, paused: !showContent)) { context in
            let models = kpiModels(now: context.date)
            let per = BentoLayout.perRow(columns: layout.columnCount)
            VStack(spacing: CGFloat(islandMetrics.cardGap)) {
                ForEach(0..<BentoLayout.kpiRows(count: models.count, columns: layout.columnCount), id: \.self) { row in
                    HStack(spacing: CGFloat(islandMetrics.cardGap)) {
                        ForEach(models[(row * per)..<min((row + 1) * per, models.count)]) { KPITile(model: $0) }
                        // A short last row keeps the tiles one width.
                        let missing = per - (min((row + 1) * per, models.count) - row * per)
                        ForEach(0..<max(missing, 0), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity) }
                    }
                    .frame(height: kpiTileHeight)
                }
            }
        }
        .frame(height: kpiExtra - CGFloat(islandMetrics.sectionSpacing))
    }

    // MARK: Layout (columns of blocks)

    /// «Editar» changes made while a debug override (`DR_ISLAND_COLUMNS`, `DR_ISLAND_DEMO`) is on: kept for this run
    /// only, so a test run never rewrites the user's saved layout.
    @State private var sessionLayout: IslandLayoutConfig?
    private var savesLayout: Bool { IslandOverrides.columns == nil && !DemoData.isOn }

    private var layout: IslandLayoutConfig {
        if let sessionLayout { return sessionLayout }
        let saved = cache.layout.value(for: layoutJSON) { IslandLayoutConfig.decode($0) }
        return IslandOverrides.columns.map { saved.resized(to: $0) } ?? saved
    }
    private var layoutWidth: CGFloat {
        isStrip
            ? max(stripWidth, CGFloat(IslandLayoutConfig.width(columns: 1, density: islandDensity)))
            : CGFloat(layout.width(density: islandDensity, style: islandStyle))
    }

    // MARK: Strip (off-centre)

    /// Off-centre the open island is a low strip: every card side by side (the columns read left to right, top to
    /// bottom), Bento's numbers first. «Editar» keeps the usual column editor.
    private var isStrip: Bool { placement != nil && !state.editingLayout }
    private var stripBlocks: [IslandBlock] { visibleColumns.flatMap { $0 } }
    private var stripColumnWidth: CGFloat { CGFloat(IslandLayoutConfig.width(columns: 1, density: islandDensity)) - 2 * Self.sidePadding }
    private var stripHasNumbers: Bool { isBento && !kpiModels.isEmpty }
    private var stripCount: Int { stripBlocks.count + (stripHasNumbers ? 1 : 0) }
    private var stripNaturalWidth: CGFloat {
        let n = CGFloat(max(stripCount, 1))
        return 2 * Self.sidePadding + n * stripColumnWidth + (n - 1) * columnGap
    }
    /// The panel is the screen: the strip keeps `IslandPlacement.stripMargin` from each side and scrolls sideways beyond.
    private var stripWidth: CGFloat { min(stripNaturalWidth, expandedSize.width - 2 * IslandPlacement.stripMargin) }
    private var stripNumbersHeight: CGFloat {
        let n = CGFloat(kpiModels.count)
        return n * kpiTileHeight + max(n - 1, 0) * CGFloat(islandMetrics.cardGap)
    }

    @ViewBuilder private var stripRow: some View {
        let row = HStack(alignment: .top, spacing: columnGap) {
            if stripHasNumbers {
                // Scrolls like the cards beside it once the numbers are taller than the strip.
                ScrollView(.vertical, showsIndicators: false) {
                    TimelineView(.periodic(from: .now, by: focusStore.timer.isRunning ? 1 : 30)) { context in
                        VStack(spacing: CGFloat(islandMetrics.cardGap)) {
                            ForEach(kpiModels(now: context.date)) { KPITile(model: $0).frame(height: kpiTileHeight) }
                        }
                    }
                    .padding(.bottom, stripNumbersHeight > maxColumnHeight ? ColumnFade.height : 0)
                }
                .defaultScrollAnchor(.top)
                .frame(width: stripColumnWidth, height: min(stripNumbersHeight, maxColumnHeight), alignment: .top)
                .columnFade(active: stripNumbersHeight > maxColumnHeight)
            }
            ForEach(stripBlocks, id: \.self) { block in
                let natural = height(of: block)
                ScrollView(.vertical, showsIndicators: false) {
                    blockView(block)
                        .environment(\.listKeyCharacters, keyCharacters(for: block))
                        .frame(width: stripColumnWidth, alignment: .topLeading)
                        .padding(.bottom, natural > maxColumnHeight ? ColumnFade.height : 0)
                }
                .defaultScrollAnchor(.top)
                .frame(width: stripColumnWidth, height: min(natural, maxColumnHeight), alignment: .top)
                .columnFade(active: natural > maxColumnHeight)
                .environment(\.islandColumnWidth, stripColumnWidth)
            }
        }
        Group {
            if stripNaturalWidth > stripWidth {
                ScrollView(.horizontal, showsIndicators: false) { row }
            } else {
                row
            }
        }
        .frame(height: columnsHeight, alignment: .top)
    }

    /// Off-centre, how far the open island moves from under the bar to stay inside the screen (the panel is the screen).
    private var stripShift: CGFloat {
        guard placement != nil else { return 0 }
        let half = expandedSize.width / 2
        return IslandPlacement.stripCentreX(
            stripWidth: layoutWidth, barCentreX: barOffset,
            screen: CGRect(x: -half, y: 0, width: expandedSize.width, height: 1)) - barOffset
    }

    // MARK: Theme and density

    @AppStorage(SettingsKey.islandTheme) private var themeName = IslandTheme.grafite.rawValue
    @AppStorage(SettingsKey.islandDensity) private var densityName = IslandDensity.regular.rawValue
    private var islandTheme: IslandTheme { IslandOverrides.theme ?? IslandTheme(stored: themeName) }
    private var islandDensity: IslandDensity { IslandOverrides.density ?? IslandDensity(stored: densityName) }
    @AppStorage(SettingsKey.islandStyle) private var styleName = IslandStyle.camadas.rawValue
    private var islandStyle: IslandStyle { IslandOverrides.style ?? IslandStyle(stored: styleName) }
    private var isBento: Bool { islandStyle == .bento }
    private var islandPalette: IslandPalette {
        islandTheme.palette.adjusted(increaseContrast: contrast == .increased, reduceTransparency: reduceTransparency)
    }
    /// Colours for what is drawn on the black notch and mini island: a light theme's tokens are tuned for a light
    /// background, so those keep Grafite's (with the same accessibility adjustments).
    private var notchPalette: IslandPalette {
        islandPalette.isLight
            ? IslandTheme.grafite.palette.adjusted(increaseContrast: contrast == .increased, reduceTransparency: reduceTransparency)
            : islandPalette
    }
    /// Ink for the header strip (logo, greeting, buttons): it sits on the collar, which stays black on light themes.
    private var headerInk: Color { islandPalette.isLight ? Color.white : Color(islandPalette.text) }
    private var islandMetrics: IslandMetrics { IslandMetrics.forDensity(islandDensity) }
    /// The gap between two columns (no divider: the cards already separate them).
    private var columnGap: CGFloat { CGFloat(islandMetrics.cardGap) * 2 }
    private static let sidePadding: CGFloat = 24

    private var columnWidth: CGFloat {
        let n = CGFloat(layout.columnCount)
        return (layoutWidth - 2 * Self.sidePadding - (n - 1) * columnGap) / n
    }

    /// The newest alerts (only the few shown are decoded from the stored history).
    private var recentAlerts: [AlertEntry] { Array(alertHistory.prefix(AlertsBlock.maxRows)) }
    private var alertHistory: [AlertEntry] { cache.alerts.value(for: historyJSON) { AlertLog.decode($0) } }

    /// Today's events per hour, and what changed since the briefing's start, newest first.
    private var todayCounts: [Int] {
        let key = IslandViewCache.DayKey(json: historyJSON, day: Calendar.current.startOfDay(for: Date()))
        return cache.todayCounts.value(for: key) { DayBriefing.hourly(alertHistory, day: $0.day) }
    }
    private var briefingEntries: [AlertEntry] {
        cache.briefing.value(for: .init(json: historyJSON, since: briefingSince)) {
            DayBriefing.entries(alertHistory, since: Date(timeIntervalSince1970: $0.since))
        }
    }

    private func openHistory() { openSettingsPage(.history) }

    private func openSettingsPage(_ page: SettingsPage) {
        UserDefaults.standard.set(page.rawValue, forKey: SettingsPage.pendingKey)
        openSettings()
        NotificationCenter.default.post(name: .showSettingsPage, object: page.rawValue)
    }

    private func isVisible(_ block: IslandBlock) -> Bool {
        switch block {
        case .claude: return true
        case .pullRequests: return !prRows(for: .authored).isEmpty || !prRows(for: .review).isEmpty
        case .sprint: return showSprint && jiraStore.status != .disabled
        case .jira: return jiraTaskRowCount > 0 || !approvalRows.isEmpty
        case .backlog: return showBacklog && jiraStore.status != .disabled
        case .focus: return showFocus
        case .history: return showHistory
        case .music: return true  // shown disabled when nothing is playing
        case .alerts: return showAlertsBlock && !recentAlerts.isEmpty && !briefingActive  // the briefing lists the same entries
        case .briefing: return briefingActive
        case .timeline: return showTimeline
        }
    }

    /// Switched on in Settings (or, for the Jira cards, Jira connected): an «Editar» tile that is off shows «desligado».
    private func isEnabled(_ block: IslandBlock) -> Bool {
        switch block {
        case .sprint: return showSprint && jiraStore.status != .disabled
        case .backlog: return showBacklog && jiraStore.status != .disabled
        case .jira: return jiraStore.status != .disabled
        case .focus: return showFocus
        case .history: return showHistory
        case .timeline: return showTimeline
        case .alerts: return showAlertsBlock
        case .claude, .pullRequests, .music, .briefing: return true
        }
    }

    private func tileState(_ block: IslandBlock) -> LayoutEditing.TileState {
        LayoutEditing.tileState(
            enabled: isEnabled(block), shown: isVisible(block),
            heldOutside: isBento && BentoLayout.isHeldOutside(block, columns: layout.columnCount), hidden: layout.isHidden(block))
    }

    private func height(of block: IslandBlock) -> CGFloat {
        let m = islandMetrics
        func card(_ content: CGFloat) -> CGFloat { CGFloat(m.card(Double(content))) }
        switch block {
        case .claude:
            return ClaudeBlock.height(store, ring: gaugeIsRing, showForecast: showForecast, showCost: showCost, metrics: m)
        case .pullRequests:
            return CGFloat(m.listCard(rows: prRows(for: gitList).count))
        case .sprint:
            let sections = sprintSections
            let counts =
                sections.isEmpty
                ? [sprintEmptyRows.count] : sections.flatMap { [$0.rows.count, $0.approvalRows.count, $0.blockedRows.count] }
            return CGFloat(m.listCard(sections: counts))
        case .jira:
            if jiraShowsApprovals { return CGFloat(m.listCard(rows: approvalRows.count)) }
            let blocked = jiraBlockedRows.count
            return CGFloat(blocked == 0 ? m.listCard(rows: jiraRows.count) : m.listCard(sections: [blocked, jiraRows.count]))
        case .backlog:
            return card(
                BacklogBlock.contentHeight(
                    groups: backlogGroups, message: backlogMessage, truncated: jiraStore.backlogTruncated, metrics: m))
        case .focus: return card(FocusBlock.contentHeight(m))
        case .history: return card(UsageHistoryChart.contentHeight(m))
        case .music: return card(MusicBlock.contentHeight(musicStore.nowPlaying, m))
        case .alerts: return card(AlertsBlock.contentHeight(rows: min(recentAlerts.count, AlertsBlock.maxRows), metrics: m))
        case .briefing: return card(BriefingBlock.contentHeight(rows: min(briefingEntries.count, BriefingBlock.maxRows), metrics: m))
        case .timeline: return card(TimelineBlock.contentHeight(m))
        }
    }

    /// The user's columns as they are, minus the blocks they hid; Bento also leaves out the blocks it shows elsewhere
    /// (numbers, dock, events strip).
    private var visibleColumns: [[IslandBlock]] {
        (isBento ? BentoLayout.listColumns(layout) : layout.columns).map { $0.filter { !layout.isHidden($0) && isVisible($0) } }
    }

    private func naturalHeight(of column: [IslandBlock]) -> CGFloat {
        var total: CGFloat = 0
        for block in column { total += height(of: block) }
        return total + CGFloat(max(column.count - 1, 0)) * CGFloat(islandMetrics.sectionSpacing)
    }

    /// Half of the screen at most (40 % for the strip off-centre); a taller column scrolls inside the island.
    private var maxColumnHeight: CGFloat { screenHeight * (placement == nil ? 0.5 : 0.4) }

    /// The bottom row under the columns: the shortcuts dock, centred, with the Doutor Finanças logo in the
    /// bottom-right corner. It is always last, so it adds to the height on its own.
    private var bottomRowHeight: CGFloat {
        if !shortcuts.isEmpty || dockMusic != nil { return ShortcutsDock.height(islandMetrics) }
        return Brand.logo == nil ? 0 : Self.logoHeight
    }
    private static let logoHeight: CGFloat = 14
    private var dockExtra: CGFloat { bottomRowHeight == 0 ? 0 : bottomRowHeight + CGFloat(islandMetrics.sectionSpacing) }

    /// The tallest column (capped) plus the dock sets the island's height.
    private var columnsHeight: CGFloat {
        if isStrip {
            let cards = stripBlocks.map(height(of:)) + (stripHasNumbers ? [stripNumbersHeight] : [])
            return min(cards.max() ?? 0, maxColumnHeight)
        }
        return min(visibleColumns.map(naturalHeight(of:)).max() ?? 0, maxColumnHeight)
    }

    /// The overview page's height; the «Gestão» page has its own, and the island glides between the two with the swipe.
    private var overviewHeight: CGFloat {
        let top = metrics.height + 6, bottom: CGFloat = 10
        if state.editingLayout {
            return top + LayoutEditor.height(layout: layout, metrics: islandMetrics, highlights: !editableKPIs.isEmpty) + bottom
        }
        return top + kpiExtra + columnsHeight + stripExtra + dockExtra + bottom
    }

    /// Cards side by side from two columns on; capped like the overview's columns, and they scroll beyond it.
    private var managementColumns: Int { layout.columnCount >= 2 ? 2 : 1 }
    private var managementGridHeight: CGFloat {
        min(IslandLayout.managementGrid(columns: managementColumns, metrics: islandMetrics), maxColumnHeight)
    }
    private var managementHeight: CGFloat {
        metrics.height + 6 + ManagementPage.topHeight(columns: managementColumns, metrics: islandMetrics) + managementGridHeight + 10
    }

    private var contentHeight: CGFloat {
        overviewHeight + (managementHeight - overviewHeight) * state.pageProgress
    }

    @ViewBuilder private var attentionDot: some View {
        if !state.expanded, !state.fullscreen, !state.splashPending, prStore.attention != .none {
            Circle()
                .fill(prStore.attention == .critical ? Color(notchPalette.red) : Color(notchPalette.amber))
                .frame(width: 7, height: 7)
                .offset(x: metrics.width / 2 + CGFloat(thickness) + 9, y: metrics.height / 2 - 3.5)
                .transition(.opacity)
        }
    }

    // MARK: Mini island (alert peek)

    private var miniHeight: CGFloat {
        let rows = peekItems.reduce(0) { $0 + ($1.kind == .splash ? IslandLayout.splashRowHeight : IslandLayout.peekRowHeight) }
        return metrics.height + 6 + max(rows, IslandLayout.peekRowHeight) + 10
    }

    /// Height of the mini island rows above the first review approval.
    private var approvalRowOffset: CGFloat {
        peekItems.prefix { $0.kind != .reviewApproved }
            .reduce(0) { $0 + ($1.kind == .splash ? IslandLayout.splashRowHeight : IslandLayout.peekRowHeight) }
    }

    /// A small island under the notch that lists only the PRs that just changed.
    private var miniIsland: some View {
        let shape = IslandShape(
            widthProgress: peekProgress, heightProgress: peekProgress,
            notchWidth: metrics.width, notchHeight: metrics.height,
            collapsedRadius: notchCornerRadius, expandedRadius: 18, closedTop: floats)
        return Color.clear
            .frame(width: IslandLayout.peekWidth, height: miniHeight)
            .background(alignment: .top) { shape.fill(Color.black) }
            .overlay(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(peekItems) { change in peekRow(change).islandUpright() }
                }
                .padding(.horizontal, 18)
                .padding(.top, metrics.height + 6)
                .frame(width: IslandLayout.peekWidth, alignment: .top)
                .opacity(peekContent)
                .scaleEffect(reduceMotion ? 1 : 0.92 + 0.08 * peekContent, anchor: .top)
            }
            .clipShape(shape)
            .background(alignment: .top) {
                if !floats {
                    IslandShoulders(
                        widthProgress: peekProgress, heightProgress: peekProgress, notchWidth: metrics.width, expandedRadius: 10
                    )
                    .fill(Color.black)
                }
            }
            .overlay(alignment: .top) {
                // Same silhouette as the mini island, stroked: the pulse hugs its border.
                IslandShape(
                    widthProgress: peekProgress, heightProgress: peekProgress,
                    notchWidth: metrics.width, notchHeight: metrics.height,
                    collapsedRadius: notchCornerRadius, expandedRadius: 18, outlineOnly: true, closedTop: floats
                )
                .stroke(alertColor, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                .shadow(color: alertColor.opacity(0.9), radius: 7)
                .opacity(alertOnMini ? alertOpacity : 0)
            }
            .overlay(alignment: .top) { if newSessionOnMini { miniSessionAnimation } }
            .overlay(alignment: .top) {
                ApprovalCelebration(
                    tick: approvalTick, approvers: approvalNames, notchWidth: metrics.width,
                    notchHeight: metrics.height, thickness: CGFloat(thickness), rowOffset: approvalRowOffset
                )
                .frame(width: IslandLayout.peekWidth, height: miniHeight, alignment: .top)
            }
            .opacity(state.expanded ? 0 : peekOpacity)
            .allowsHitTesting(false)
    }

    /// The new-session comet and flash, drawn on the mini island's outline instead of the notch ring (which is hidden then).
    @ViewBuilder private var miniSessionAnimation: some View {
        let t = CGFloat(thickness)
        let outline = IslandShape(
            widthProgress: peekProgress, heightProgress: peekProgress, notchWidth: metrics.width, notchHeight: metrics.height,
            collapsedRadius: notchCornerRadius, expandedRadius: 18, outlineOnly: true, closedTop: floats)
        let segments: [(from: CGFloat, to: CGFloat, opacity: Double, width: CGFloat)] = [
            (0.30, 0.20, 0.20, 0), (0.20, 0.10, 0.45, 0.5), (0.10, 0.03, 0.80, 1), (0.03, 0, 1, 2),
        ]
        ZStack {
            ForEach(segments.indices, id: \.self) { i in
                let s = segments[i]
                outline.trim(from: min(max(newSessionLap - s.from, 0), 1), to: min(max(newSessionLap - s.to, 0), 1))
                    .stroke(
                        i == segments.count - 1 ? Color.white : Color(notchPalette.green),
                        style: StrokeStyle(lineWidth: t + s.width, lineCap: .round)
                    )
                    .shadow(color: Color(notchPalette.green).opacity(0.9 * s.opacity), radius: 3 + 4 * s.opacity)
                    .opacity(s.opacity)
            }
            outline.stroke(Color(notchPalette.green), style: StrokeStyle(lineWidth: t + 1.5, lineCap: .round))
                .shadow(color: Color(notchPalette.green).opacity(0.9), radius: 7)
                .opacity(newSessionFlash)
        }
        .frame(width: IslandLayout.peekWidth, height: miniHeight, alignment: .top)
    }

    @ViewBuilder private func peekRow(_ change: PRChange) -> some View {
        if change.kind == .splash { splashRow } else { alertRow(change) }
    }

    /// The Doutor Finanças logo, centred, for the launch splash.
    @ViewBuilder private var splashRow: some View {
        if let logo = Brand.logo {
            SplashLogo(image: logo)
                .frame(height: 28)
                .frame(maxWidth: .infinity)
                .frame(height: IslandLayout.splashRowHeight)
        }
    }

    private func alertRow(_ change: PRChange) -> some View {
        HStack(spacing: 6) {
            Circle().fill(change.tone.color(in: notchPalette)).frame(width: 7, height: 7).frame(width: 14)
            Text(change.kind.origin).font(.system(size: 9, weight: .bold)).foregroundStyle(Color(notchPalette.textTertiary))
            Text(change.ref).font(.caption2.monospacedDigit()).foregroundStyle(Color(notchPalette.textSecondary))
            Text(change.title).font(.caption).foregroundStyle(Color(notchPalette.text).opacity(0.9)).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            RowTag(change.label, change.tone.color(in: notchPalette))
        }
        .frame(height: IslandLayout.peekRowHeight)
    }

    /// Blue dot that stays until the island is opened and closed; sits next to the attention dot.
    @ViewBuilder private var newsDot: some View {
        if alertDot, !state.expanded, !state.fullscreen, !state.splashPending, !prStore.unseen.isEmpty {
            Circle()
                .fill(PRChange.Tone.info.color(in: notchPalette))
                .frame(width: 7, height: 7)
                .offset(x: metrics.width / 2 + CGFloat(thickness) + 9 + (prStore.attention != .none ? 11 : 0), y: metrics.height / 2 - 3.5)
                .transition(.scale.combined(with: .opacity))
        }
    }

    /// Alerts that arrive while the island is open: the mini island cannot come down over it, so they show here,
    /// floating just under the notch for a few seconds. A click dismisses them.
    @ViewBuilder private var openNotice: some View {
        if state.expanded, !state.openNotice.isEmpty {
            let tone = state.openNotice.map(\.tone).max() ?? .info
            VStack(alignment: .leading, spacing: 0) {
                ForEach(state.openNotice) { change in noticeRow(change) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(width: IslandLayout.peekWidth)
            .background {
                // Opaque: the theme's raised surface is translucent and the cards under it would show through.
                let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
                ZStack {
                    shape.fill(Color(islandPalette.isLight ? .white : .black)); shape.fill(Color(islandPalette.surfaceRaised))
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(tone.color(in: islandPalette), lineWidth: 1.5))
            .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
            .contentShape(Rectangle())
            .onTapGesture { state.openNotice = [] }
            .islandUpright()
            .padding(.top, metrics.height + 4)
            .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: state.openNotice)
            .islandTip("Novo aviso · clica para fechar")
        }
    }

    private func noticeRow(_ change: PRChange) -> some View {
        HStack(spacing: 6) {
            Circle().fill(change.tone.color(in: islandPalette)).frame(width: 7, height: 7).frame(width: 14)
            Text(change.kind.origin).font(.system(size: 9, weight: .bold)).foregroundStyle(Color(islandPalette.textTertiary))
            Text(change.ref).font(.caption2.monospacedDigit()).foregroundStyle(Color(islandPalette.textSecondary))
            Text(change.title).font(.caption).foregroundStyle(Color(islandPalette.text).opacity(0.9)).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            RowTag(change.label, change.tone.color(in: islandPalette))
        }
        .frame(height: IslandLayout.peekRowHeight)
    }

    /// Full ring flashing in the change's colour, drawn even when the normal border is turned off.
    private var alertRing: some View {
        let t = showBorder ? CGFloat(thickness) : 3
        return NotchRing(cornerRadius: notchCornerRadius + t / 2, inset: t / 2, closed: floats)
            .stroke(alertColor, style: StrokeStyle(lineWidth: t + 1.5, lineCap: .round))
            .shadow(color: alertColor.opacity(0.9), radius: 7)
            .frame(width: metrics.width + 2 * t, height: metrics.height + (floats ? 2 * t : t))
            .offset(y: floats ? -t : 0)
            .opacity(state.expanded || state.fullscreen || alertOnMini ? 0 : alertOpacity)
            .allowsHitTesting(false)
    }

    private func playAlertPulse() {
        guard alertPulse, !state.expanded else { return }
        alertTone = prStore.lastChanges.map(\.tone).max() ?? .info
        alertOnMini = alertBanner
        flashAlert(times: 2)
    }

    /// Quick flashes, each starting once the previous one has faded.
    private func flashAlert(times: Int, after delay: Double = 0) {
        guard times > 0 else { return }
        withAnimation(.easeOut(duration: 0.18).delay(delay)) {
            alertOpacity = 1
        } completion: {
            withAnimation(.easeIn(duration: 0.55).delay(0.02)) {
                alertOpacity = 0
            } completion: {
                flashAlert(times: times - 1, after: 0.1)
            }
        }
    }

    private var anyRefreshing: Bool { store.isRefreshing || prStore.isRefreshing || jiraStore.isRefreshing }

    /// Mirror of the attention dot: that one sits right of the notch, this one left of it.
    @ViewBuilder private var syncIndicator: some View {
        if !state.expanded, !state.splashPending, syncing || anyRefreshing {
            SyncIcon()
                .offset(x: -(metrics.width / 2 + CGFloat(thickness) + 11), y: metrics.height / 2 - 5)
                .transition(.opacity)
        }
    }

    private func color(forFraction fraction: Double) -> Color {
        Brand.color(forFraction: fraction, amber: amber, red: red, palette: notchPalette)
    }

    private var ringOpacity: Double {
        if store.status == .ok { return 1 }
        return store.isEstimate ? 0.75 : 0.45
    }

    private var statusColor: Color {
        store.hasValue ? color(forFraction: store.sessionFraction) : Color(notchPalette.neutral)
    }

    // MARK: Side (left or right edge)

    private var isSide: Bool { placement?.isSide == true }
    private var leftEdge: Bool { placement?.edge == .left }
    /// The open card on a side: one column of the density's width, with the cards one under the other.
    private var sideCardWidth: CGFloat { CGFloat(IslandLayoutConfig.width(columns: 1, density: islandDensity)) }
    private var sideCardHeight: CGFloat {
        let numbers = stripHasNumbers ? stripNumbersHeight + CGFloat(islandMetrics.sectionSpacing) : 0
        let dock = shortcuts.isEmpty ? 0 : ShortcutsDock.height(islandMetrics) + CGFloat(islandMetrics.sectionSpacing)
        let natural = 6 + metrics.height + CGFloat(islandMetrics.sectionSpacing) + numbers + naturalHeight(of: stripBlocks) + dock + 10
        return min(natural, expandedSize.height - 2 * IslandPlacement.sideMargin)
    }
    /// Level with the bar, moved to stay inside the panel (which is as tall as the visible frame).
    private func sideCentreY(height: CGFloat) -> CGFloat {
        IslandPlacement.sideCardY(cardHeight: height, barCentreY: sideBarY, visible: CGRect(origin: .zero, size: expandedSize))
    }
    /// Where something of `width` starts beside the bar, towards the middle of the screen.
    private func besideBarX(width: CGFloat) -> CGFloat {
        let inner = IslandPlacement.sideBarSize.width + IslandPlacement.sideMargin
        return leftEdge ? inner : expandedSize.width - inner - width
    }

    @ViewBuilder private var sideLayers: some View {
        let bar = IslandPlacement.sideBarSize
        ZStack(alignment: .topLeading) {
            Color.clear
            sideCard
                .offset(x: besideBarX(width: sideCardWidth), y: sideCentreY(height: sideCardHeight) - sideCardHeight / 2)
            sidePeek
            TimelineView(.periodic(from: .now, by: focusStore.timer.isRunning ? 1 : 60)) { context in
                IslandSideBar(
                    parts: barParts(now: context.date), claudeColor: statusColor,
                    claudeFraction: store.hasValue ? store.sessionFraction : nil, palette: notchPalette, leftEdge: leftEdge,
                    thickness: CGFloat(thickness), pulseColor: alertColor,
                    pulseOpacity: alertOnMini || state.expanded ? 0 : alertOpacity)
            }
            .modifier(LiquidEffect(angle: state.liquidAngle, amount: state.liquidAmount, centreY: nil))
            .offset(x: leftEdge ? 0 : expandedSize.width - bar.width, y: sideBarY - bar.height / 2)
            .opacity(state.fullscreen ? 0 : 1)
            .allowsHitTesting(false)
        }
        .frame(width: expandedSize.width, height: expandedSize.height, alignment: .topLeading)
    }

    private var sideCard: some View {
        VStack(spacing: CGFloat(islandMetrics.sectionSpacing)) {
            HStack(spacing: 2) {
                Spacer(minLength: 0)
                refreshButton
                gearButton
            }
            .frame(height: metrics.height)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: CGFloat(islandMetrics.sectionSpacing)) {
                    if stripHasNumbers {
                        TimelineView(.periodic(from: .now, by: focusStore.timer.isRunning ? 1 : 30)) { context in
                            VStack(spacing: CGFloat(islandMetrics.cardGap)) {
                                ForEach(kpiModels(now: context.date)) { KPITile(model: $0).frame(height: kpiTileHeight) }
                            }
                        }
                    }
                    ForEach(stripBlocks, id: \.self) { block in
                        blockView(block).environment(\.listKeyCharacters, keyCharacters(for: block))
                    }
                }
                .frame(width: stripColumnWidth, alignment: .topLeading)
            }
            .defaultScrollAnchor(.top)
            .environment(\.islandColumnWidth, stripColumnWidth)
            // Only the app shortcuts: the dock's music end and the logo do not fit one column (the bar shows the music).
            if !shortcuts.isEmpty {
                ShortcutsDock(shortcuts: shortcuts, music: nil)
                    .frame(maxWidth: stripColumnWidth)
                    .frame(height: ShortcutsDock.height(islandMetrics))
            }
        }
        .padding(.horizontal, Self.sidePadding)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .frame(width: sideCardWidth, height: sideCardHeight, alignment: .top)
        .background {
            IslandBackground(theme: islandTheme, palette: islandPalette, collarHeight: 0, reduceTransparency: reduceTransparency)
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .preferredColorScheme(islandPalette.isLight ? .light : .dark)
        .foregroundStyle(Color(islandPalette.text))
        // Grows out of the bar, sideways.
        .scaleEffect(x: showContent || reduceMotion ? 1 : 0.6, y: 1, anchor: leftEdge ? .leading : .trailing)
        .opacity(showContent ? 1 : 0)
        .allowsHitTesting(showContent)
    }

    /// The mini island on a side: a card beside the bar with the alerts, level with it.
    @ViewBuilder private var sidePeek: some View {
        let width = IslandLayout.peekWidth
        let rows = peekItems.reduce(0) { $0 + ($1.kind == .splash ? IslandLayout.splashRowHeight : IslandLayout.peekRowHeight) }
        let height = max(rows, IslandLayout.peekRowHeight) + 20
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(peekItems) { change in peekRow(change) }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .opacity(peekContent)
        .frame(width: width, height: height, alignment: .top)
        .background(shape.fill(Color.black))
        .overlay {
            shape.stroke(alertColor, lineWidth: 4.5)
                .shadow(color: alertColor.opacity(0.9), radius: 7)
                .opacity(alertOnMini ? alertOpacity : 0)
        }
        .overlay(alignment: .top) { ConfettiBurst(tick: confettiTick).allowsHitTesting(false) }
        .overlay(alignment: .top) {
            // `notchHeight: 4` puts the avatars level with the rows (they start 10 pt down, as here).
            ApprovalCelebration(
                tick: approvalTick, approvers: approvalNames, notchWidth: width, notchHeight: 4,
                thickness: CGFloat(thickness), rowOffset: approvalRowOffset, avatarsLeading: !leftEdge
            )
            .frame(width: width, height: height, alignment: .top)
        }
        .scaleEffect(x: reduceMotion ? 1 : 0.6 + 0.4 * min(max(peekProgress, 0), 1), y: 1, anchor: leftEdge ? .leading : .trailing)
        .opacity(state.expanded ? 0 : min(peekOpacity, Double(min(max(peekProgress, 0), 1))))
        .offset(x: besideBarX(width: width), y: sideCentreY(height: height) - height / 2)
        .allowsHitTesting(false)
    }

    // MARK: Bar (off-centre)

    /// Off-centre, the closed island shows the day's numbers in a line; it gives way to the island and the mini island.
    @ViewBuilder private var islandBar: some View {
        if placement != nil, !isSide {
            let shown = !state.expanded && state.peek.isEmpty
            TimelineView(.periodic(from: .now, by: focusStore.timer.isRunning ? 1 : 60)) { context in
                IslandBar(parts: barParts(now: context.date), claudeColor: statusColor, palette: notchPalette)
            }
            .islandUpright()
            .frame(width: metrics.width, height: metrics.height)
            .opacity(shown ? 1 : 0)
            .animation(shown ? .easeIn(duration: 0.2).delay(0.3) : nil, value: shown)
            .allowsHitTesting(false)
        }
    }

    private func barParts(now: Date) -> [IslandBarPart] {
        let jiraOn = jiraStore.status != .disabled && jiraStore.status != .notConfigured
        let track = musicStore.nowPlaying.map { $0.artist.isEmpty ? $0.title : "\($0.artist) – \($0.title)" }
        return IslandBarSummary.parts(
            claudeFraction: store.hasValue ? store.sessionFraction : nil,
            prCount: prStore.snapshot.authored.count + prStore.snapshot.reviewRequested.count,
            prAttention: prStore.attention,
            jira: jiraOn ? (jiraStore.tasks.count, jiraStore.approvals.count) : nil,
            focusRemaining: focusStore.timer.isRunning ? focusStore.timer.remaining(now: now, focusStore.config) : nil,
            nowPlaying: track)
    }

    // MARK: Collapsed ring

    /// The ring stays away while the island or the mini island is up, and from launch until the splash has finished.
    private var ringHidden: Bool { state.expanded || !state.peek.isEmpty || state.splashPending }

    @ViewBuilder private var ring: some View {
        if showBorder, !state.fullscreen {
            let t = CGFloat(thickness)
            let shape = NotchRing(cornerRadius: notchCornerRadius + t / 2, inset: t / 2, closed: floats)
            ZStack {
                shape.stroke(Color.white.opacity(0.14), style: StrokeStyle(lineWidth: t))
                if store.hasValue, store.sessionFraction > 0.001 {
                    // Dimmed while the last refresh failed, so a stale value is not mistaken for a live one.
                    shape.trim(from: 0, to: store.sessionFraction)
                        .stroke(statusColor.opacity(ringOpacity), style: StrokeStyle(lineWidth: t + 1.5 * glow, lineCap: .round))
                        .shadow(color: statusColor.opacity((0.45 + 0.5 * glow) * ringOpacity), radius: 2.5 + 5 * glow)
                } else if !store.hasValue && store.status != .loading {
                    shape.stroke(Color(notchPalette.neutral).opacity(0.6), style: StrokeStyle(lineWidth: t, dash: [3, 4]))
                }
                focusRing(shape, thickness: t)
                if isOffline {
                    shape.stroke(Color(notchPalette.red), style: StrokeStyle(lineWidth: t + 1.5, lineCap: .round))
                        .shadow(color: Color(notchPalette.red).opacity(0.8), radius: 5)
                }
                newSessionComet(shape, thickness: t)
                shape.stroke(Color(notchPalette.green), style: StrokeStyle(lineWidth: t + 1.5, lineCap: .round))
                    .shadow(color: Color(notchPalette.green).opacity(0.9), radius: 7)
                    .opacity(newSessionFlash)
            }
            .overlay {
                RingSweep(base: shape, sweep: sweep)
                    .stroke(Color.white.opacity(0.95 * sweepOpacity), style: StrokeStyle(lineWidth: t, lineCap: .round))
                    .shadow(color: .white.opacity(0.8 * sweepOpacity), radius: 4)
            }
            .frame(width: metrics.width + 2 * t, height: metrics.height + (floats ? 2 * t : t))
            .offset(y: floats ? -t : 0)
            .opacity(ringHidden ? 0 : 1)
            // Hidden at once when the island opens (the open spring would otherwise leave it fading while the shape grows);
            // it comes back softly, after the island has closed.
            .animation(ringHidden ? nil : .easeIn(duration: 0.25).delay(0.35), value: ringHidden)
            .animation(.easeInOut(duration: 0.8), value: store.sessionFraction)
            .animation(.easeInOut(duration: 0.4), value: isOffline)
        }
    }

    /// While the Pomodoro runs, its elapsed time fills the border (blue for focus, green for a break) on top of the Claude
    /// ring, which stays visible dimmed underneath. Hidden when the timer is stopped.
    @ViewBuilder private func focusRing(_ shape: NotchRing, thickness t: CGFloat) -> some View {
        if focusStore.timer.isRunning {
            let tint = focusStore.timer.phase == .focus ? Color(notchPalette.accent) : Color(notchPalette.green)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let progress = max(focusStore.timer.progress(now: context.date, focusStore.config), 0.004)
                ZStack {
                    shape.stroke(Color.black.opacity(0.55), style: StrokeStyle(lineWidth: t))  // knocks the usage ring back
                    shape.stroke(tint.opacity(0.22), style: StrokeStyle(lineWidth: t))
                    shape.trim(from: 0, to: progress)
                        .stroke(tint, style: StrokeStyle(lineWidth: t + 0.5, lineCap: .round))
                        .shadow(color: tint.opacity(0.6), radius: 3)
                        .animation(.linear(duration: 1), value: progress)
                }
            }
            .transition(.opacity)
        }
    }

    /// A comet with a fading tail: head and three tail segments, each trimmed from the same ring.
    @ViewBuilder private func newSessionComet(_ shape: NotchRing, thickness t: CGFloat) -> some View {
        let segments: [(from: CGFloat, to: CGFloat, opacity: Double, width: CGFloat)] = [
            (0.30, 0.20, 0.20, 0), (0.20, 0.10, 0.45, 0.5), (0.10, 0.03, 0.80, 1), (0.03, 0, 1, 2),
        ]
        ForEach(segments.indices, id: \.self) { i in
            let s = segments[i]
            shape.trim(from: min(max(newSessionLap - s.from, 0), 1), to: min(max(newSessionLap - s.to, 0), 1))
                .stroke(
                    i == segments.count - 1 ? Color.white : Color(notchPalette.green),
                    style: StrokeStyle(lineWidth: t + s.width, lineCap: .round)
                )
                .shadow(color: Color(notchPalette.green).opacity(0.9 * s.opacity), radius: 3 + 4 * s.opacity)
                .opacity(s.opacity)
        }
    }

    /// Two small sparkles beside the notch that pop and spin while the border lights up.
    @ViewBuilder private var newSessionSparkles: some View {
        if newSessionSparkle > 0 {
            ForEach([-1.0, 1.0], id: \.self) { side in
                Image(systemName: "sparkle")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(side < 0 ? Color(notchPalette.green) : Color.white)
                    .shadow(color: Color(notchPalette.green).opacity(0.9), radius: 4)
                    .scaleEffect(0.3 + 0.9 * newSessionSparkle)
                    .rotationEffect(.degrees(side * 90 * (1 - newSessionSparkle)))
                    .opacity(newSessionSparkle)
                    // Beside the mini island when it announces the session, beside the notch otherwise.
                    .offset(
                        x: side * ((newSessionOnMini ? IslandLayout.peekWidth : metrics.width) / 2 + CGFloat(thickness) + 16),
                        y: metrics.height / 2 - 6
                    )
                    .allowsHitTesting(false)
            }
        }
    }

    /// A new Claude session has started: a comet laps the border, the border lights up as it closes, sparkles pop.
    private func playNewSessionAnimation() {
        guard showBorder, !state.expanded, !state.fullscreen else { return }
        withTransaction(Transaction(animation: nil)) {
            newSessionLap = 0; newSessionFlash = 0; newSessionSparkle = 0
        }
        if reduceMotion {
            // No comet or sparkles: the border only lights up.
            withAnimation(.easeOut(duration: 0.2)) {
                newSessionFlash = 1
            } completion: {
                withAnimation(.easeIn(duration: 0.7)) { newSessionFlash = 0 }
            }
            return
        }
        // On the next turn, so the reset above lands before the lap starts.
        Task {
            withAnimation(.easeInOut(duration: 1.25)) { newSessionLap = 1.3 }
            // The border lights up as the head comes back to where it started.
            try? await Task.sleep(for: .seconds(0.95))
            withAnimation(.easeOut(duration: 0.2)) {
                newSessionFlash = 1; newSessionSparkle = 1
            }
            withAnimation(.easeIn(duration: 0.7).delay(0.2)) { newSessionFlash = 0 }
            withAnimation(.easeIn(duration: 0.6).delay(0.55)) { newSessionSparkle = 0 }
        }
    }

    private func playUpdateAnimation() {
        guard showBorder, !state.expanded else { return }
        // Reset without animation first, otherwise the sweep would start from where the last one ended.
        withTransaction(Transaction(animation: nil)) {
            sweep = 0; sweepOpacity = reduceMotion ? 0 : 1
        }
        if reduceMotion {
            // No sweep along the border: only the glow pulses.
            withAnimation(.easeOut(duration: 0.25)) {
                glow = 1
            } completion: {
                withAnimation(.easeIn(duration: 0.8)) { glow = 0 }
            }
            return
        }
        // On the next turn, so the reset above lands before the sweep starts.
        Task {
            withAnimation(.easeInOut(duration: 0.95)) { sweep = 1.22 }
            withAnimation(.easeOut(duration: 0.25)) { glow = 1 }
            withAnimation(.easeIn(duration: 0.8).delay(0.25)) { glow = 0 }
            withAnimation(.easeIn(duration: 0.3).delay(0.75)) { sweepOpacity = 0 }
        }
    }

    // MARK: Island body

    // Speed and bounce come from Settings; the effect decides how width and height are staged.
    private var speed: Double { min(max(animSpeed, 0.5), 3) }
    private var openDamping: Double { 0.92 - 0.38 * min(max(animBounce, 0), 1) }
    private var effect: IslandEffect { IslandEffect(stored: effectName) }

    private struct Motion {
        var width: Animation
        var height: Animation
        var contentDelay: TimeInterval
    }

    private func motion(opening: Bool) -> Motion {
        if reduceMotion {
            // A short, even resize: no overshoot, no staging, no delay before the content fades in.
            let a = Animation.easeInOut(duration: 0.2)
            return Motion(width: a, height: a, contentDelay: 0)
        }
        let s = speed
        let damp = openDamping
        func spring(_ response: Double, _ damping: Double) -> Animation {
            .spring(response: response / s, dampingFraction: min(max(damping, 0.3), 0.97))
        }
        switch effect {
        case .spring:
            return opening
                ? Motion(width: spring(0.42, damp), height: spring(0.54, damp - 0.06), contentDelay: 0.10 / s)
                : Motion(width: spring(0.34, damp + 0.22), height: spring(0.38, damp + 0.2), contentDelay: 0)
        case .genie:
            let open = Animation.timingCurve(0.3, 0.0, 0.15, 1.0, duration: 0.62 / s)
            let close = Animation.timingCurve(0.55, 0.0, 0.85, 0.35, duration: 0.42 / s)
            return Motion(width: opening ? open : close, height: opening ? open : close, contentDelay: 0.14 / s)
        case .drop:
            return opening
                ? Motion(width: spring(0.5, damp - 0.05).delay(0.14 / s), height: spring(0.5, damp - 0.12), contentDelay: 0.16 / s)
                : Motion(width: .easeIn(duration: 0.26 / s), height: .easeIn(duration: 0.3 / s).delay(0.08 / s), contentDelay: 0)
        case .dissolve:
            let a = opening ? Animation.easeOut(duration: 0.36 / s) : .easeIn(duration: 0.26 / s)
            return Motion(width: a, height: a, contentDelay: 0.08 / s)
        case .hinge:
            let a = opening ? spring(0.55, damp) : spring(0.36, damp + 0.2)
            return Motion(width: a, height: a, contentDelay: 0.14 / s)
        case .slit:
            return opening
                ? Motion(width: .easeOut(duration: 0.3 / s), height: spring(0.46, damp).delay(0.22 / s), contentDelay: 0.34 / s)
                : Motion(width: .easeIn(duration: 0.26 / s).delay(0.2 / s), height: .easeIn(duration: 0.26 / s), contentDelay: 0)
        }
    }

    /// How the open island follows its content growing or shrinking (a section expanded, a block added).
    private var resizeAnimation: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45 / speed, dampingFraction: min(openDamping + 0.1, 0.95))
    }

    /// Scale and blur the details start from (and return to) while they fade in or out.
    private var contentFrom: (x: CGFloat, y: CGFloat, blur: CGFloat) {
        if reduceMotion { return (1, 1, 0) }
        switch effect {
        case .spring: return (0.84, 0.84, 8)
        case .genie: return (0.5, 0.6, 6)
        case .drop: return (0.9, 0.6, 4)
        case .slit: return (1, 1, 0)
        case .dissolve: return (1, 1, 14)
        case .hinge: return (0.92, 0.92, 0)
        }
    }

    private var island: some View {
        let from = contentFrom
        let shape = IslandShape(
            widthProgress: widthProgress, heightProgress: heightProgress,
            notchWidth: metrics.width, notchHeight: metrics.height,
            funnel: effect == .genie && !reduceMotion, collapsedRadius: notchCornerRadius, closedTop: floats)
        let hinge = effect == .hinge && !reduceMotion ? -78 * (1 - min(max(heightProgress, 0), 1)) : 0
        return Color.clear
            .frame(width: layoutWidth, height: contentHeight)
            .animation(state.isSwiping ? nil : resizeAnimation, value: contentHeight)
            .animation(resizeAnimation, value: layoutWidth)
            .background(alignment: .top) {
                IslandBackground(
                    theme: islandTheme, palette: islandPalette, collarHeight: metrics.height + 6,
                    reduceTransparency: reduceTransparency
                )
                .clipShape(shape)
            }
            .overlay(alignment: .topLeading) { watermark.islandUpright().opacity(showContent ? 1 : 0) }  // fixed: it stays on both pages
            .overlay(alignment: .topTrailing) {
                HStack(alignment: .top, spacing: 2) {
                    liveBadge
                    if !state.editingLayout { managementButton }
                    if state.page == .overview { editButton }
                    refreshButton
                    gearButton
                }
                .islandUpright()
            }
            .overlay(alignment: .bottom) {
                if showManagement, !state.editingLayout {
                    IslandPageDots(page: state.page) { state.go(to: $0) }
                        .islandUpright()
                        .opacity(showContent ? 1 : 0)
                        .allowsHitTesting(showContent)
                }
            }
            .overlay(alignment: .top) {
                IslandPager(progress: state.pageProgress, width: layoutWidth, alignment: floats ? .bottom : .top) {
                    details
                } second: {
                    managementPage
                }
                .frame(width: layoutWidth, height: contentHeight, alignment: floats ? .bottom : .top)
                .islandUpright()
                .scaleEffect(x: showContent ? 1 : from.x, y: showContent ? 1 : from.y, anchor: .top)
                .blur(radius: showContent ? 0 : from.blur)
                .opacity(showContent ? 1 : 0)
                .allowsHitTesting(showContent)
                .environment(\.islandContentHidden, !showContent)
            }
            .clipShape(shape)
            // After the clip: the shoulders sit just outside the island's frame, joining its top to the screen edge.
            .background(alignment: .top) {
                if !floats {
                    IslandShoulders(
                        widthProgress: widthProgress, heightProgress: heightProgress, notchWidth: metrics.width,
                        funnel: effect == .genie && !reduceMotion
                    )
                    .fill(Color(islandPalette.collar))
                    .allowsHitTesting(false)
                }
            }
            .rotation3DEffect(.degrees(hinge), axis: (x: 1, y: 0, z: 0), anchor: .top, perspective: 0.5)
    }

    /// «ao vivo» with a green dot while the readings are current; «sem ligação» in red when they are stale.
    @ViewBuilder private var liveBadge: some View {
        let colour = isOffline ? Color(notchPalette.red) : Color(notchPalette.green)
        HStack(spacing: 5) {
            Circle().fill(colour).frame(width: 6, height: 6)
                .background(Circle().fill(colour.opacity(0.25)).padding(-3))
            Text(isOffline ? "sem ligação" : "ao vivo").font(.system(size: 11))
        }
        .foregroundStyle(headerInk.opacity(0.65))
        .padding(.trailing, 6)
        .frame(height: metrics.height)
        .islandTip(isOffline ? "Sem ligação: os números podem estar desatualizados" : "Os dados atualizam-se sozinhos")
        .scaleEffect(showContent || reduceMotion ? 1 : 0.5)
        .opacity(showContent ? 1 : 0)
        .allowsHitTesting(showContent)
    }

    /// Turns to the «Gestão» page (the sprint charts) and back; the same as swiping sideways or the dots at the bottom.
    /// Always shown: with the page turned off in the settings, clicking it turns the page on, so the charts are one
    /// click away instead of hidden behind a setting.
    private var managementButton: some View {
        let onCharts = showManagement && state.page == .management
        return Button(action: {
            if !showManagement { showManagement = true }
            state.go(to: onCharts ? .overview : .management)
        }) {
            Image(systemName: "chart.line.uptrend.xyaxis").font(.system(size: 12, weight: .medium))
                .foregroundStyle(onCharts ? Color(notchPalette.accent) : headerInk.opacity(0.65))
                .frame(width: 24, height: 24)
                .background(RoundedRectangle(cornerRadius: 7).fill(onCharts ? Color(notchPalette.accent).opacity(0.18) : .clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .islandTip(onCharts ? "Voltar à vista geral" : "Gestão: gráficos da sprint")
        .padding(.top, (metrics.height - 24) / 2)
        .scaleEffect(showContent || reduceMotion ? 1 : 0.5)
        .opacity(showContent ? 1 : 0)
        .allowsHitTesting(showContent)
    }

    /// Enters and leaves the «Editar» mode, where the blocks become tiles that are dragged to a new place.
    private var editButton: some View {
        let editing = state.editingLayout
        return Button(action: {
            withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.9)) { state.editingLayout.toggle() }
        }) {
            Group {
                if editing {
                    Text("Concluído").font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(notchPalette.accent))
                        .padding(.horizontal, 8)
                } else {
                    Image(systemName: "pencil").font(.system(size: 12, weight: .medium)).foregroundStyle(headerInk.opacity(0.65))
                        .frame(width: 24)
                }
            }
            .frame(height: 24)
            .background(RoundedRectangle(cornerRadius: 7).fill(editing ? Color(notchPalette.accent).opacity(0.18) : .clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .islandTip(editing ? "Terminar a edição" : "Editar layout")
        .padding(.top, (metrics.height - 24) / 2)
        .scaleEffect(showContent || reduceMotion ? 1 : 0.5)
        .opacity(showContent ? 1 : 0)
        .allowsHitTesting(showContent)
    }

    /// Same as «Atualizar agora» (⌘R) in the menu bar; restarting the app stays in that menu.
    private var refreshButton: some View {
        Button(action: {
            store.refreshNow(); prStore.refreshNow(); jiraStore.refreshNow()
        }) {
            Image(systemName: "arrow.clockwise").font(.system(size: 12)).foregroundStyle(headerInk.opacity(0.65))
                .frame(width: 24, height: 24).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .islandTip("Atualizar agora")
        .padding(.top, (metrics.height - 24) / 2)
        .scaleEffect(showContent || reduceMotion ? 1 : 0.5)
        .opacity(showContent ? 1 : 0)
        .allowsHitTesting(showContent)
    }

    private var gearButton: some View {
        Button(action: openSettings) {
            Image(systemName: "gearshape").font(.system(size: 13)).foregroundStyle(headerInk.opacity(0.65))
                .frame(width: 24, height: 24).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .islandTip("Definições")
        .padding(.top, (metrics.height - 24) / 2)
        .padding(.trailing, 20)
        .scaleEffect(showContent || reduceMotion ? 1 : 0.5)
        .opacity(showContent ? 1 : 0)
        .allowsHitTesting(showContent)
    }

    /// The longest key a card can show, so its rows' titles line up. Jira cards share one width (every task the
    /// island knows), so the Sprint, Jira and Backlog cards line up with each other too.
    private func keyCharacters(for block: IslandBlock) -> Int? {
        switch block {
        case .pullRequests:
            ListKeyColumn.longest((prStore.snapshot.authored + prStore.snapshot.reviewRequested).map { "#\($0.number)" })
        case .sprint, .jira, .backlog:
            ListKeyColumn.longest(
                (jiraStore.tasks + jiraStore.approvals + jiraStore.sprintTasks + jiraStore.backlog.flatMap(\.tasks)).map(\.key))
        default:
            nil
        }
    }

    @ViewBuilder private func blockView(_ block: IslandBlock) -> some View {
        switch block {
        case .claude: ClaudeBlock(store: store, costStore: costStore, showCost: showCost)
        case .pullRequests:
            let list = gitList
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(
                    title: "Pull requests", icon: "arrow.triangle.pull", source: .pullRequests,
                    count: gitTabs.isEmpty ? prCount(list).nonZero : nil
                ) {
                    if !gitTabs.isEmpty {
                        SegmentedTabs(
                            tabs: [
                                .init(
                                    id: TwoListTab.first.rawValue, title: "Meus", count: prCount(.authored),
                                    badge: badge(prChanges(.authored))),
                                .init(
                                    id: TwoListTab.second.rawValue, title: "A rever", count: prCount(.review),
                                    badge: badge(prChanges(.review))),
                            ],
                            selection: Binding(get: { state.gitTab.rawValue }, set: { state.gitTab = TwoListTab(rawValue: $0) ?? .first }))
                    }
                }
                PullRequestSection(list: list, rows: prRows(for: list), changes: rowChanges, showsHeader: false) { setShowAll(list, $0) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blockCard()
        case .sprint:
            let sections = sprintSections
            let single = sections.count == 1
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(
                    title: single ? sections[0].sprint.name : sections.isEmpty ? "Sprint atual" : "Sprints atuais",
                    icon: "flag.checkered", source: .sprint
                ) {
                    if showManagement {
                        Button {
                            state.go(to: .management)
                        } label: {
                            Image(systemName: "chart.xyaxis.line")
                        }
                        .buttonStyle(.plain).islandTip("Gestão")
                    }
                    if single { SprintBar(sprint: sections[0].sprint).islandTip(SprintBar.tooltip(sections[0].sprint)) }
                }
                if sections.isEmpty {
                    JiraSection(title: "As minhas até ao fim", rows: sprintEmptyRows, changes: rowChanges, myName: jiraStore.myName) { _ in
                    }
                }
                ForEach(Array(sections.enumerated()), id: \.element.id) { index, section in
                    let key = section.sprint.id.map(String.init) ?? section.sprint.name
                    let label = single ? "" : section.sprint.name + " · "
                    let mine = section.openCount
                    let approvals = section.approvalCount
                    if index > 0 { ListRule() }
                    // The user's tasks, then approvals, then the blocked ones at the end; a rule only between lists that show.
                    JiraSection(
                        title: single ? "As minhas · \(mine)" : label + SprintInfo.remainingLabel(section.sprint.remaining(now: Date())),
                        rows: section.rows, changes: rowChanges, myName: jiraStore.myName, rowOptions: jiraRowOptions
                    ) { setSprintList("t" + key, $0) }
                    if !section.approvalRows.isEmpty && !section.rows.isEmpty { ListRule() }
                    JiraSection(
                        title: label + "Aprovações · \(approvals)", rows: section.approvalRows, changes: rowChanges,
                        myName: jiraStore.myName,
                        rowOptions: jiraRowOptions
                    ) { setSprintList("a" + key, $0) }
                    if !section.blockedRows.isEmpty && !(section.rows.isEmpty && section.approvalRows.isEmpty) { ListRule() }
                    JiraSection(
                        title: label + "Bloqueadas · \(section.blockedCount)", rows: section.blockedRows, changes: rowChanges,
                        myName: jiraStore.myName, isAlert: true, rowOptions: jiraRowOptions
                    ) { setSprintList("b" + key, $0) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blockCard(active: !sections.isEmpty)
        case .jira:
            let showsApprovals = jiraShowsApprovals
            VStack(alignment: .leading, spacing: 0) {
                CardHeader(
                    title: "Jira", icon: "checklist", source: .jira,
                    count: jiraTabs.isEmpty ? (showsApprovals ? approvalCount : jiraStore.tasks.count).nonZero : nil
                ) {
                    if !jiraTabs.isEmpty {
                        SegmentedTabs(
                            tabs: [
                                .init(
                                    id: TwoListTab.first.rawValue, title: "Tasks", count: jiraStore.tasks.count,
                                    badge: badge(jiraChanges(jiraStore.tasks))),
                                .init(
                                    id: TwoListTab.second.rawValue, title: "Aprovações", count: approvalCount,
                                    badge: badge(jiraChanges(outOfSprintApprovals))),
                            ],
                            selection: Binding(get: { state.jiraTab.rawValue }, set: { state.jiraTab = TwoListTab(rawValue: $0) ?? .first })
                        )
                    }
                }
                if showsApprovals {
                    JiraSection(
                        title: "Aprovações", rows: approvalRows, changes: rowChanges, myName: jiraStore.myName, showsHeader: false,
                        rowOptions: jiraRowOptions
                    ) { state.showAllApprovals = $0 }
                } else {
                    let blocked = jiraBlockedTasks.count
                    JiraSection(
                        title: "Bloqueadas · \(blocked)", rows: jiraBlockedRows, changes: rowChanges, myName: jiraStore.myName,
                        isAlert: true, rowOptions: jiraRowOptions
                    ) { state.showAllBlocked = $0 }
                    if blocked > 0 && !jiraRows.isEmpty { ListRule() }
                    JiraSection(
                        title: "Restantes · \(jiraStore.tasks.filter { !$0.isBlocked }.count)", rows: jiraRows, changes: rowChanges,
                        myName: jiraStore.myName, showsHeader: blocked > 0, rowOptions: jiraRowOptions
                    ) { state.showAllJira = $0 }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .blockCard()
        case .backlog:
            BacklogBlock(
                groups: backlogGroups, message: backlogMessage, truncated: jiraStore.backlogTruncated,
                changes: rowChanges, myName: jiraStore.myName, showAll: setShowAllBacklog)
        case .focus: FocusBlock(store: focusStore)
        case .history: if showHistory { UsageHistoryChart(history: store.history, amber: amber, red: red) }
        case .music: MusicBlock(store: musicStore)
        case .alerts: AlertsBlock(entries: recentAlerts, openAll: openHistory)
        case .briefing:
            BriefingBlock(entries: briefingEntries, since: Date(timeIntervalSince1970: briefingSince), dismiss: { Briefing.dismiss() })
        case .timeline: TimelineBlock(counts: todayCounts, showBriefing: { Briefing.activate() }, openDetails: { openSettingsPage(.day) })
        }
    }

    private var details: some View {
        VStack(spacing: CGFloat(islandMetrics.sectionSpacing)) {
            if state.editingLayout {
                let available = kpiAvailable
                LayoutEditor(
                    layout: layout, columnWidth: columnWidth, columnGap: columnGap,
                    state: tileState, highlights: editableKPIs, highlightEnabled: { available.contains($0) },
                    save: { if savesLayout { layoutJSON = $0.encoded() } else { sessionLayout = $0 } })
            } else {
                overviewContent
            }
        }
        .padding(.horizontal, Self.sidePadding)
        .padding(.top, floats ? 10 : metrics.height + 6)
        .padding(.bottom, floats ? metrics.height + 6 : 10)
        .frame(maxHeight: .infinity, alignment: floats ? .bottom : .top)
        .preferredColorScheme(islandPalette.isLight ? .light : .dark)
        .foregroundStyle(Color(islandPalette.text))
    }

    /// The overview's cards: the Bento numbers, the columns, the events strip and the dock row.
    @ViewBuilder private var overviewContent: some View {
        // Floating at the bottom the dock goes on top, away from the bar (as it is below the cards under the notch).
        if floats { dockRow }
        if isStrip {
            stripRow
        } else {
            if kpiRows > 0 { kpiGrid }
            columnsRow
        }
        if showsEventStrip {
            BentoEventStrip(entries: recentAlerts, slots: eventSlots, openAll: openHistory)
        }
        if !floats { dockRow }
    }

    @ViewBuilder private var dockRow: some View {
        if bottomRowHeight > 0 {
            ZStack {
                if !shortcuts.isEmpty || dockMusic != nil { ShortcutsDock(shortcuts: shortcuts, music: dockMusic) }
                brandLogo.frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(height: bottomRowHeight)
        }
    }

    /// The user's columns side by side, each scrolling on its own past the height cap.
    private var columnsRow: some View {
        HStack(alignment: .top, spacing: columnGap) {
            ForEach(Array(visibleColumns.enumerated()), id: \.offset) { index, column in
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: CGFloat(islandMetrics.sectionSpacing)) {
                        ForEach(column, id: \.self) { block in
                            blockView(block)
                                .environment(\.listKeyCharacters, keyCharacters(for: block))
                        }
                    }
                    .frame(width: columnWidth, alignment: .topLeading)
                    // Room to scroll the last card above the fade (only when the column overflows).
                    .padding(.bottom, naturalHeight(of: column) > maxColumnHeight ? ColumnFade.height : 0)
                }
                .defaultScrollAnchor(.top)  // a column that grows while open keeps its top in view
                .frame(width: columnWidth, height: min(naturalHeight(of: column), maxColumnHeight), alignment: .top)
                .columnFade(active: naturalHeight(of: column) > maxColumnHeight)
                .environment(\.islandColumnWidth, columnWidth)
            }
        }
        .frame(height: columnsHeight, alignment: .top)
    }

    /// The second page: the manager's burndown, in the same side padding as the overview.
    private var managementPage: some View {
        ManagementPage(store: managementStore, columns: managementColumns, gridHeight: managementGridHeight)
            .padding(.horizontal, Self.sidePadding)
            .padding(.top, floats ? 10 : metrics.height + 6)
            .padding(.bottom, floats ? metrics.height + 6 : 10)
            .frame(maxHeight: .infinity, alignment: floats ? .bottom : .top)
            .preferredColorScheme(islandPalette.isLight ? .light : .dark)
            .foregroundStyle(Color(islandPalette.text))
    }

    /// The Doutor Finanças logo, small and quiet, in the island's bottom-right corner (next to the dock).
    @ViewBuilder private var brandLogo: some View {
        if let logo = Brand.logo {
            Image(nsImage: logo).renderingMode(.template).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                .foregroundStyle(Color(islandPalette.textSecondary))
                .frame(height: Self.logoHeight)
                .opacity(0.7)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }

    /// The island's header, level with the notch: with room (2+ columns at Normal), the greeting and today's date.
    /// It sits on the theme's collar, which stays black on the light theme.
    @ViewBuilder private var watermark: some View {
        let ink = headerInk
        HStack(spacing: 10) {
            if layout.columnCount >= 2 && islandMetrics.rowHasMeta {
                TimelineView(.everyMinute) { context in
                    (Text(Greeting.text(for: context.date)).fontWeight(.semibold)
                        + Text(
                            " · "
                                + context.date.formatted(
                                    .dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(Locale(identifier: "pt_PT")))
                        )
                        .foregroundColor(ink.opacity(0.55)))
                        .font(.system(size: CGFloat(islandMetrics.bodySize)))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                }
            }
        }
        .frame(height: metrics.height)
        .padding(.leading, Self.sidePadding)
        .allowsHitTesting(false)
    }

    private var statusMessage: String? {
        if store.isRefreshing { return "A atualizar…" }
        if store.isEstimate && store.status == .rateLimited { return "Estimado a partir dos logs locais · API limitada\(store.retryHint)" }
        if store.isEstimate { return "Estimado a partir dos logs locais" }
        switch store.status {
        case .ok, .loading: return nil
        case .noCredentials: return "Faz login no Claude Code"
        case .unauthorized: return "Sessão expirada — abre o Claude Code"
        case .offline: return "Sem ligação — último valor"
        case .rateLimited: return "API de uso limitou os pedidos\(store.retryHint) — último valor"
        }
    }

    private func bar(fraction: Double, color: Color, height: CGFloat) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(islandPalette.text).opacity(0.14))
                Capsule().fill(color).frame(width: geo.size.width * fraction)
            }
        }
        .frame(height: height)
    }

    @ViewBuilder private func resetLabel(_ date: Date?, prefix: String) -> some View {
        if let date {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                Text("\(prefix) \(RemainingTime.string(until: date, now: context.date))")
                    .font(.caption2).foregroundStyle(Color(islandPalette.textSecondary))
            }
        }
    }
}
