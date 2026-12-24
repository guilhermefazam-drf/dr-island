import AppKit
import DrIslandCore
import SwiftUI

/// Keeps one `IslandInstance` per screen in sync with the connected displays and the settings.
@MainActor
final class IslandController {
    private let store: UsageStore
    private let prStore: PullRequestStore
    private let jiraStore: JiraStore
    private let musicStore: MusicStore
    private let costStore: CostStore
    private let focusStore: FocusStore
    private let managementStore: ManagementStore
    private let openSettings: () -> Void
    private var instances: [CGDirectDisplayID: IslandInstance] = [:]
    private var monitors: [Any] = []
    /// When each alert source last finished a reading, for the daily briefing.
    private var lastRefresh: [String: Date] = [:]
    /// When each briefing source began failing (cleared by a reading that works).
    private var failingSince: [String: Date] = [:]
    private static let briefingSources = ["github", "jira"]

    init(
        store: UsageStore, prStore: PullRequestStore, jiraStore: JiraStore, musicStore: MusicStore, costStore: CostStore,
        focusStore: FocusStore, managementStore: ManagementStore, openSettings: @escaping () -> Void
    ) {
        self.store = store
        self.prStore = prStore
        self.jiraStore = jiraStore
        self.musicStore = musicStore
        self.costStore = costStore
        self.focusStore = focusStore
        self.managementStore = managementStore
        self.openSettings = openSettings
    }

    func start() {
        sync()
        if let path = ProcessInfo.processInfo.environment["DR_ISLAND_SNAPSHOT"] {
            DispatchQueue.main.asyncAfter(deadline: .now() + IslandOverrides.snapshotDelay) { [weak self] in
                // The sharpest screen, so a render does not come out at 1x when an external monitor is picked.
                self?.instances.values.max { $0.scale < $1.scale }?.writeSnapshot(to: path)
            }
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) {
            [weak self] _ in
            MainActor.assumeIsolated {
                self?.sync()
                // The system keeps settling the display layout (and moving windows) for a moment after the notification.
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(0.6))
                    self?.sync()
                }
            }
        }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.instances.values.forEach {
                    $0.collapseIfHoverDisabled(); $0.releaseBriefingIfDismissed()
                }
                self?.sync()
            }
        }
        NotificationCenter.default.addObserver(forName: .islandPreviewEffect, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.instances.values.forEach { $0.preview() } }
        }
        NotificationCenter.default.addObserver(forName: .prChangesDetected, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                let changes = self?.prStore.lastChanges ?? []
                // The launch splash is not an alert, so it shows even with the alert banner turned off.
                guard Settings.alertBanner || changes.allSatisfy({ $0.kind == .splash }) else { return }
                self?.peekTargets(splash: changes.allSatisfy { $0.kind == .splash }).forEach { $0.peek(changes) }
            }
        }
        // The daily briefing: what changed since the previous day, once a day, once GitHub and Jira have both read
        // successfully today, so what changed overnight is already in the log. A failed reading (no network right after
        // a wake) does not count; a source failing for half an hour is given up on (`DayBriefing.readingCounts`).
        NotificationCenter.default.addObserver(forName: .sourceRefreshed, object: nil, queue: .main) { [weak self] note in
            let source = note.object as? String
            MainActor.assumeIsolated {
                guard let self, let source else { return }
                let now = Date()
                let usable = note.userInfo?["usable"] as? Bool ?? true
                if usable { self.failingSince[source] = nil } else if self.failingSince[source] == nil { self.failingSince[source] = now }
                if DayBriefing.readingCounts(usable: usable, failingSince: self.failingSince[source], now: now) {
                    self.lastRefresh[source] = now
                }
                self.openBriefingIfDue()
            }
        }
        NotificationCenter.default.addObserver(forName: .islandHotKey, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                // The screen under the pointer, so the shortcut opens the island you are looking at.
                let point = NSEvent.mouseLocation
                let target = self.instances.values.first { $0.containsMouse(point) } ?? self.instances.values.first
                target?.toggleFromHotKey()
            }
        }
        let handler: (NSEvent) -> Void = { [weak self] _ in
            MainActor.assumeIsolated {
                let point = NSEvent.mouseLocation
                self?.instances.values.forEach { $0.mouseMoved(at: point) }
            }
        }
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved], handler: handler) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(
            matching: [.mouseMoved],
            handler: { event in
                handler(event); return event
            })
        {
            monitors.append(local)
        }
        // Clicks on other apps (the panel lets them through wherever the island is not) close the island's popover.
        let outside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.instances.values.forEach { $0.clickedOutside() } }
        }
        if let outside { monitors.append(outside) }
        // A horizontal two-finger swipe over an open island turns its page; the event is swallowed so nothing else scrolls.
        let scroll = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel]) { [weak self] event in
            nonisolated(unsafe) let scrolled = event  // delivered on the main thread; only handed to the main actor for a moment
            let consumed = MainActor.assumeIsolated { self?.routeScroll(scrolled) ?? false }
            return consumed ? nil : event
        }
        if let scroll { monitors.append(scroll) }
    }

    /// The island under the pointer decides whether the scroll is a page swipe; true swallows the event.
    private func routeScroll(_ event: NSEvent) -> Bool {
        let point = NSEvent.mouseLocation
        guard let target = instances.values.first(where: { $0.containsMouse(point) }) else { return false }
        return target.scroll(event, at: point)
    }

    /// Where the mini island comes down: every island, or (by default) only the one under the pointer, so one alert
    /// does not flash on every monitor.
    /// The launch splash greets every screen.
    private func peekTargets(splash: Bool) -> [IslandInstance] {
        if splash || Settings.alertPeekAllScreens { return Array(instances.values) }
        let point = NSEvent.mouseLocation
        return (instances.values.first { $0.containsMouse(point) } ?? instances.values.first).map { [$0] } ?? []
    }

    private func openBriefingIfDue() {
        // Both alert sources must have read: the first to finish alone would leave the other's overnight changes out.
        guard Self.briefingSources.allSatisfy({ lastRefresh[$0] != nil }) else { return }
        let point = NSEvent.mouseLocation
        guard let target = instances.values.first(where: { $0.containsMouse(point) }) ?? instances.values.first,
            let summary = Briefing.runDailyIfDue(refreshes: Self.briefingSources.compactMap { lastRefresh[$0] })
        else { return }
        // The mini island announces it; the full block waits for the next time the island is opened.
        target.peek([PRChange(prID: "briefing", ref: "Resumo", title: summary, kind: .briefing)])
    }

    // MARK: Screens

    /// The notch screen (or the main one), used when "all screens" is off and by the settings preview.
    static func targetScreen() -> NSScreen? {
        if !Settings.targetScreenIsMain, let notched = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) { return notched }
        return NSScreen.screens.first
    }

    /// Detected notch size for `screen`, straight from the system (no per-model table), before user fine-tuning.
    /// `DR_ISLAND_PLACEMENT` makes every screen look like one without a notch, so the bar can be rendered on a MacBook.
    static func detectedMetrics(for screen: NSScreen) -> NotchMetrics {
        NotchGeometry.metrics(
            screenWidth: screen.frame.width,
            safeAreaTop: IslandOverrides.placement == nil ? screen.safeAreaInsets.top : 0,
            auxLeftWidth: screen.auxiliaryTopLeftArea?.width,
            auxRightWidth: screen.auxiliaryTopRightArea?.width,
            menuBarHeight: screen.frame.maxY - screen.visibleFrame.maxY
        )
    }

    static let notchPadding: CGFloat = 0.5
    /// The extra pixel belongs on the left: the widened shape landed on the right only, so the whole notch moves 1 px left.
    static let notchShift: CGFloat = -0.5

    /// Where the island goes on `screen`: nil at the default place, around the notch or at the top centre.
    static func placement(for screen: NSScreen) -> IslandPlacement? {
        IslandPlacement.effective(stored: Settings.placement(forScreen: screen.stableID), override: IslandOverrides.placement)
    }

    /// The camera cut-out on `screen` (nil without one), so a bar dropped over it goes back into the notch.
    static func notchRect(for screen: NSScreen) -> CGRect? {
        let m = detectedMetrics(for: screen)
        guard m.hasNotch else { return nil }
        return NotchGeometry.topCenteredFrame(
            screenFrame: screen.frame, size: CGSize(width: m.width, height: m.height), centerOffset: m.centerOffset)
    }

    /// The closed island at `placement` on `screen`, in screen coordinates.
    static func closedRect(at placement: IslandPlacement?, on screen: NSScreen) -> CGRect {
        let m = currentMetrics(for: screen, placement: placement)
        return placement?.barRect(screen: screen.frame, visible: screen.visibleFrame, barHeight: m.height)
            ?? NotchGeometry.topCenteredFrame(
                screenFrame: screen.frame, size: CGSize(width: m.width, height: m.height), centerOffset: m.centerOffset)
    }

    /// Fine-tuning only applies to real notches; the pill on other screens keeps its fixed size, and off-centre it
    /// becomes the bar (`IslandPlacement.barWidth` wide, as tall as the menu bar), which everything drawn around the
    /// pill then follows. A bar dragged out of the notch is measured as on a screen without one.
    private static func currentMetrics(for screen: NSScreen, placement: IslandPlacement?) -> NotchMetrics {
        if placement != nil {
            var bar = NotchGeometry.metrics(
                screenWidth: screen.frame.width, safeAreaTop: 0, auxLeftWidth: nil, auxRightWidth: nil,
                menuBarHeight: screen.frame.maxY - screen.visibleFrame.maxY)
            bar.width = IslandPlacement.barWidth
            return bar
        }
        var m = detectedMetrics(for: screen)
        guard m.hasNotch else { return m }
        let defaults = UserDefaults.standard
        // The width from the menu bar areas is one physical pixel (0.5 pt at 2x) short of the black cut-out, which left
        // the border partly hidden behind it; the user's own adjustment comes on top.
        m.width = max(40, m.width + notchPadding + defaults.double(forKey: SettingsKey.notchWidthAdjust))
        m.centerOffset += notchShift
        m.height = max(16, m.height + defaults.double(forKey: SettingsKey.notchHeightAdjust))
        return m
    }

    private func islandScreens() -> [NSScreen] {
        guard Settings.showIsland else { return [] }
        if Settings.showOnAllScreens {
            let off = Settings.disabledScreens
            return NSScreen.screens.filter { !off.contains($0.stableID) }
        }
        return Self.targetScreen().map { [$0] } ?? []
    }

    private func sync() {
        var seen = Set<CGDirectDisplayID>()
        for screen in islandScreens() {
            guard let id = screen.displayID else { continue }
            seen.insert(id)
            let instance =
                instances[id]
                ?? IslandInstance(
                    store: store, prStore: prStore, jiraStore: jiraStore, musicStore: musicStore, costStore: costStore,
                    focusStore: focusStore, managementStore: managementStore, openSettings: openSettings)
            instances[id] = instance
            let placement = Self.placement(for: screen)
            instance.update(screen: screen, metrics: Self.currentMetrics(for: screen, placement: placement), placement: placement)
        }
        for (id, instance) in instances where !seen.contains(id) {
            instance.close()
            instances[id] = nil
        }
    }
}
