import AppKit
import DrIslandCore
import SwiftUI

/// One island: its own panel, expansion state and hover logic, bound to a single screen.
@MainActor
final class IslandInstance {
    private let store: UsageStore
    private let prStore: PullRequestStore
    private let jiraStore: JiraStore
    private let musicStore: MusicStore
    private let costStore: CostStore
    private let focusStore: FocusStore
    private let managementStore: ManagementStore
    private let openSettings: () -> Void
    private let state = IslandState()
    private var panel: IslandPanel?
    private(set) var metrics = NotchMetrics(width: 184, height: 32, hasNotch: true)
    private var screenFrame = CGRect.zero
    private var visibleFrame = CGRect.zero
    /// The screen's `stableID`, under which a drag saves the placement.
    private(set) var screenID = ""
    /// Where the island was dragged; nil = the default place (around the notch, or the top centre).
    private(set) var placement: IslandPlacement?
    private var displayID: CGDirectDisplayID?
    private var fullscreenTimer: Timer?
    private var spaceObserver: Any?
    private var collapseWork: DispatchWorkItem?
    /// True while the settings preview holds the island open; hover logic stays out of the way.
    private var previewing = false
    private var peekWork: DispatchWorkItem?
    /// Alerts that arrived during the settings preview or over a full-screen app: the mini island shows them later,
    /// so none is lost because the pointer happened to be over the island.
    private var heldPeek: [PRChange] = []
    private var noticeWork: DispatchWorkItem?
    /// Opened by the global shortcut: stays open until the shortcut is pressed again (or Escape), however the pointer moves.
    private var pinned = false
    private let swiper = IslandPageSwiper()
    private var expandedAt: Date?
    /// The morning briefing opened the island and holds it until it is read, dismissed or 30 s pass.
    private var briefingPinned = false
    private var briefingWork: DispatchWorkItem?
    /// Away from the notch the island opens only once the pointer rests on it, so a drag does not open it halfway.
    private var hoverWork: DispatchWorkItem?
    private var restingHover = RestingHover(delay: IslandInstance.hoverDelay)
    private static let hoverDelay: TimeInterval = 0.4
    private var isDragging = false
    /// The last drag reading and when it came, for the liquid stretch (`LiquidDrag`).
    private var lastDragDelta = CGVector.zero
    private var lastDragTime = Date()
    private var dragVelocity = CGVector.zero
    /// Springs the stretch back once the pointer stops moving (no drag event comes while it rests).
    private var liquidSettleWork: DispatchWorkItem?
    /// Where the panel belongs; it is only away from it while the island is dragged or flying back.
    private var homeFrame = CGRect.zero
    /// How far from home the island was let go: a panel rebuilt for the new place starts there, not at its destination.
    private var arrival = CGVector.zero
    private var flight: DisplayTicker?
    private let dropHint = IslandDropHint()
    private var hintedEdge: IslandPlacement.Edge??
    /// How much bigger the island gets when it is picked up.
    private static let liftScale: CGFloat = 1.05
    /// How far the panel reaches past the edge the island is docked to: room for its glow and its shadow, and for the
    /// long shape it may still have when it arrives (the bar turning into the column on a side, and back).
    private static let bleed: CGFloat = 160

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
        // The controls can come and go under a pointer that does not move: what takes clicks has to follow them.
        state.playingWidthChanged = { [weak self] in
            guard let self, !self.state.expanded, !self.previewing else { return }
            self.panel?.ignoresMouseEvents = !self.overControls(NSEvent.mouseLocation)
        }
        // The border waits for the launch splash; if it never plays here (a screen plugged in later, the island opened first), do not keep it away.
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            MainActor.assumeIsolated { self?.state.splashPending = false }
        }
    }

    /// Panel size: always the maximum, so content height changes never resize the window.
    private var panelSize: CGSize {
        if placement?.isSide == true {
            return CGSize(width: Self.sidePanelWidth, height: visibleFrame.height)
        }
        let size = IslandLayout.panelSize(metrics, screenWidth: screenFrame.width)
        // Off-centre it spans the whole screen, so the bar and the strip can sit anywhere across it.
        return placement == nil ? size : CGSize(width: screenFrame.width, height: size.height)
    }
    /// The side panel fits the widest card (one Normal column with the biggest text) beside the bar.
    private static let sidePanelWidth = IslandPlacement.sidePanelWidth(
        columnWidth: CGFloat(IslandLayoutConfig.width(columns: 1, density: .regular) * IslandTextScale.range.upperBound / 100))
    /// On a side: the bar's centre measured from the panel's top.
    private var sideBarY: CGFloat {
        guard let placement, placement.isSide else { return 0 }
        let bar = placement.barRect(screen: screenFrame, visible: visibleFrame, barHeight: metrics.height)
        return visibleFrame.maxY - bar.midY
    }
    /// The bar's centre on the screen (off-centre), or the notch's.
    private var barCentreX: CGFloat { placement?.barCentreX(in: screenFrame) ?? screenFrame.midX + metrics.centerOffset }
    /// The open island's centre: under the bar, kept inside the screen.
    private var stripCentreX: CGFloat {
        placement == nil
            ? barCentreX : IslandPlacement.stripCentreX(stripWidth: state.visibleWidth, barCentreX: barCentreX, screen: screenFrame)
    }
    /// What is actually visible while expanded (for hover hit-testing).
    private var visibleExpandedSize: CGSize {
        CGSize(width: state.visibleWidth, height: max(state.visibleHeight, state.hitHeight, metrics.height))
    }

    /// Creates or repositions the panel; does nothing when neither the screen frame nor the metrics changed.
    func update(screen: NSScreen, metrics newMetrics: NotchMetrics, placement newPlacement: IslandPlacement?) {
        let unchanged =
            metrics == newMetrics
            && !IslandPlacement.needsRebuild(
                screen: screenFrame, visible: visibleFrame, placement: placement,
                newScreen: screen.frame, newVisible: screen.visibleFrame, newPlacement: newPlacement)
        // AppKit moves windows itself when a display is unplugged; the panel's real frame has to match too, not just our inputs.
        // AppKit rounds the panel's origin to whole points on some displays (a notch shift of 0.5 pt ends up as 0), so the frame
        // is compared with a tolerance: an exact match rebuilt the whole view on every settings change and cut its animations short.
        if let panel, unchanged, let locked = panel.lockedFrame, panel.frame.isClose(to: locked) { return }
        // Something else changed while the island was flying home: it is rebuilt there, not on its way.
        if flight != nil { settle() }
        metrics = newMetrics
        screenFrame = screen.frame
        visibleFrame = screen.visibleFrame
        placement = newPlacement
        screenID = screen.stableID
        displayID = screen.displayID
        let frame =
            placement?.panelFrame(screen: screen.frame, visible: screen.visibleFrame, height: panelSize.height, sideWidth: panelSize.width)
            ?? NotchGeometry.topCenteredFrame(screenFrame: screen.frame, size: panelSize, centerOffset: metrics.centerOffset)

        let view = IslandView(
            metrics: metrics, expandedSize: panelSize, state: state, store: store, prStore: prStore, jiraStore: jiraStore,
            musicStore: musicStore, costStore: costStore, focusStore: focusStore, managementStore: managementStore,
            openSettings: openSettings, screenHeight: screen.frame.height, screenWidth: screen.frame.width,
            placement: placement, barOffset: barCentreX - frame.midX, sideBarY: sideBarY)
        let edge = placement?.edge ?? .top
        let outer = Self.outset(frame, past: edge)
        let host = NSHostingView(rootView: view.padding(Self.side(of: edge), Self.bleed))
        host.sizingOptions = []
        host.frame = CGRect(origin: .zero, size: outer.size)

        if panel == nil {
            panel = IslandPanel(frame: outer)
            panel?.dragZone = { [weak self] in MainActor.assumeIsolated { self?.dragRect } }
            panel?.onDrag = { [weak self] event in MainActor.assumeIsolated { self?.handleDrag(event) } }
        }
        panel?.contentView = host
        homeFrame = outer
        movePanel(by: arrival)
        panel?.orderFrontRegardless()
        startFullscreenWatch()
    }

    private static func side(of edge: IslandPlacement.Edge) -> Edge.Set {
        switch edge {
        case .top: .top
        case .bottom: .bottom
        case .left: .leading
        case .right: .trailing
        }
    }

    private static func outset(_ frame: CGRect, past edge: IslandPlacement.Edge) -> CGRect {
        var outer = frame
        switch edge {
        case .top: outer.size.height += bleed
        case .bottom: outer.origin.y -= bleed; outer.size.height += bleed
        case .left: outer.origin.x -= bleed; outer.size.width += bleed
        case .right: outer.size.width += bleed
        }
        return outer
    }

    private func movePanel(by offset: CGVector) {
        let frame = homeFrame.offsetBy(dx: offset.dx, dy: offset.dy)
        panel?.lockedFrame = frame
        panel?.setFrame(frame, display: true)
    }

    /// Hides the border and dots while an app is in full screen. The Space change is reported as it starts, but the
    /// system only marks the Space as full screen once the transition ends, so a fast poll (a cheap query) runs for a
    /// few seconds after each change to catch that moment, and then stops.
    private func startFullscreenWatch() {
        refreshFullscreen()
        guard spaceObserver == nil else { return }
        spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.watchFullscreenTransition() }
        }
    }

    /// Polls the full-screen state 5 times a second for `fullscreenSettle` seconds after a Space change.
    private func watchFullscreenTransition() {
        refreshFullscreen()
        fullscreenTimer?.invalidate()
        let until = Date().addingTimeInterval(Self.fullscreenSettle)
        fullscreenTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshFullscreen()
                if Date() >= until { self?.fullscreenTimer?.invalidate(); self?.fullscreenTimer = nil }
            }
        }
    }

    /// Long enough for the full-screen animation to end, even on a slow Mac.
    private static let fullscreenSettle: TimeInterval = 4

    private func refreshFullscreen() {
        let now = displayID.map(FullscreenDetector.isFullscreen(displayID:)) ?? false
        if state.fullscreen != now {
            state.fullscreen = now
            if !now { showHeldPeek() }
        }
        applyFullscreenHiding()
    }
    /// Floating at the bottom, the bar would sit on the fullscreen app's own controls: it goes away until the app
    /// leaves fullscreen. At the top it stays as under the notch (border and dots hidden, alerts still shown).
    private var hiddenForFullscreen: Bool { state.fullscreen && (placement?.edge == .bottom || placement?.isSide == true) }

    private func applyFullscreenHiding() {
        guard let panel else { return }
        let alpha: CGFloat = hiddenForFullscreen ? 0 : 1
        if panel.alphaValue != alpha { panel.alphaValue = alpha }
        if hiddenForFullscreen {
            panel.ignoresMouseEvents = true
            cancelHoverOpen()
        }
    }

    func close() {
        musicStore.setIslandOpen(false, id: ObjectIdentifier(self))
        fullscreenTimer?.invalidate()
        fullscreenTimer = nil
        if let spaceObserver { NSWorkspace.shared.notificationCenter.removeObserver(spaceObserver) }
        spaceObserver = nil
        cancelCollapse()
        panel?.orderOut(nil)
        endFlight()
        dropHint.hide()
        panel?.contentView = nil
        panel = nil
    }

    /// Pixels per point of the screen this island is on.
    var scale: CGFloat { panel?.backingScaleFactor ?? 1 }

    /// Development aid: opens the island and writes what the panel renders to a PNG (no screen-recording permission needed).
    func writeSnapshot(to path: String) {
        if ProcessInfo.processInfo.environment["DR_ISLAND_COLLAPSED"] == nil {
            setExpanded(true, reason: "snapshot")
            pinned = true  // the real pointer must not close it before the snapshot
            // `DR_ISLAND_EDIT=1` renders the «Editar» mode's tiles instead of the cards.
            if ProcessInfo.processInfo.environment["DR_ISLAND_EDIT"] == "1" { state.editingLayout = true }
        }
        // `DR_ISLAND_PAGE=management` renders the «Gestão» page instead, after giving Jira time to answer.
        let showsManagement = ProcessInfo.processInfo.environment["DR_ISLAND_PAGE"] == "management"
        if showsManagement { state.go(to: .management) }
        // `DR_ISLAND_PEEK=1` (with `DR_ISLAND_COLLAPSED`) fires a sample alert first, so the mini island is in the render;
        // `DR_ISLAND_PEEK=<kind>` (a `PRChange.Kind` raw value, e.g. ciFailed, approved, claudeSession) picks which one.
        // These are the same tests as the settings' «Testar» buttons.
        let peek = ProcessInfo.processInfo.environment["DR_ISLAND_PEEK"]
        let peeks = peek != nil
        if peek == PRChange.Kind.claudeSession.rawValue {
            NotificationCenter.default.post(name: .newSessionTest, object: nil)
        } else if peeks {
            NotificationCenter.default.post(name: .prAlertTest, object: peek.flatMap(PRChange.Kind.init(rawValue:))?.rawValue)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (showsManagement ? 20 : peeks ? 1.5 : 2.5)) { [weak self] in
            MainActor.assumeIsolated {
                guard let view = self?.panel?.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
        }
    }

    func containsMouse(_ point: CGPoint) -> Bool { screenFrame.contains(point) }

    /// A scroll event over this island: a horizontal two-finger swipe turns the page. True when the event was consumed.
    func scroll(_ event: NSEvent, at point: CGPoint) -> Bool {
        guard Settings.showManagement, state.expanded, !state.editingLayout, !previewing, expandedRect.contains(point) else { return false }
        return swiper.handle(event, state: state, width: state.visibleWidth) { [weak state] in state?.go(to: $0) }
    }

    /// A click on another app: closes what is popped up inside the island.
    func clickedOutside() { state.outsideClicks += 1 }

    func toggleFromHotKey() {
        guard !previewing else { return }
        if state.expanded {
            pinned = false
            state.editingLayout = false
            setExpanded(false, reason: "atalho")
        } else {
            pinned = true
            setExpanded(true, reason: "atalho")
        }
    }

    /// Opens the island on the day briefing, holds it for a while, then lets it close by itself.
    func showBriefing() {
        guard !previewing, panel != nil else { return }
        setExpanded(true, reason: "briefing")
        pinned = true
        briefingPinned = true
        briefingWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.briefingPinned else { return }
                self.briefingPinned = false
                if !self.expandedRect.contains(NSEvent.mouseLocation) {
                    self.pinned = false; self.setExpanded(false, reason: "briefing-fim")
                }
            }
        }
        briefingWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: work)
    }

    /// Once the briefing is dismissed the island goes back to the usual hover rules.
    func releaseBriefingIfDismissed() {
        guard briefingPinned, !Briefing.isActive else { return }
        briefingPinned = false
        briefingWork?.cancel()
        pinned = false
    }

    func collapseIfHoverDisabled() {
        guard
            HoverRule.closesWhenHoverIsOff(
                expandOnHover: Settings.expandOnHover, expanded: state.expanded, previewing: previewing, pinned: pinned)
        else { return }
        setExpanded(false, reason: "hover-desligado")
    }

    /// Plays the current show/hide effect: closes first if open, then opens, holds and closes again.
    func preview() {
        guard !previewing else { return }
        previewing = true
        state.isPreview = true
        panel?.ignoresMouseEvents = true
        Task { [weak self] in await self?.playPreview() }
    }

    private func playPreview() async {
        if state.expanded {
            setExpanded(false, reason: "pre-visualizacao")
            try? await Task.sleep(for: .seconds(0.9))
        }
        setExpanded(true, reason: "pre-visualizacao")
        panel?.ignoresMouseEvents = true
        try? await Task.sleep(for: .seconds(1.8))
        previewing = false
        setExpanded(false, reason: "pre-visualizacao")
        try? await Task.sleep(for: .seconds(1))
        state.isPreview = false
    }

    /// Shows a mini island with only what changed for a few seconds. The panel stays click-through and the
    /// full island still opens on hover, which replaces the mini one.
    func peek(_ changes: [PRChange]) {
        guard panel != nil else { return }
        // Over a full-screen app (a video, a presentation, a shared screen) alerts wait unless the user wants them there;
        // with the island open they show inside it, since the mini island would only come down once it closed.
        switch PeekRoute.route(
            changes, expanded: state.expanded, previewing: previewing,
            fullscreen: state.fullscreen, peekOverFullscreen: Settings.alertPeekFullscreen)
        {
        case .drop:
            return
        case .hold:
            heldPeek = PeekRoute.merge(heldPeek, changes, limit: IslandLayout.maxPeekRows)
        case .insideOpenIsland:
            showOpenNotice(changes)
        case .show:
            // Alerts that arrive while the mini island is still up (the GitHub and Jira readings land seconds apart) are
            // added to it: replacing it made the first one vanish before it could be read.
            state.peek = PeekRoute.merge(state.peek, changes, limit: IslandLayout.maxPeekRows)
            peekWork?.cancel()
            let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.state.peek = [] } }
            peekWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5 + 0.5 * Double(state.peek.count - 1), execute: work)
        }
    }

    /// The notice inside the open island: a little longer than the mini island, since the user may be reading a card.
    private func showOpenNotice(_ changes: [PRChange]) {
        state.openNotice = PeekRoute.merge(state.openNotice, changes, limit: IslandLayout.maxPeekRows)
        noticeWork?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.state.openNotice = [] } }
        noticeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 5 + 0.5 * Double(state.openNotice.count - 1), execute: work)
    }

    /// Shows the alerts held while the island was open, now that it has closed.
    private func showHeldPeek() {
        guard !heldPeek.isEmpty, !previewing, !state.expanded, !state.fullscreen || Settings.alertPeekFullscreen else { return }
        let held = heldPeek
        heldPeek = []
        peek(held)
    }

    // MARK: Hover

    private var hotRect: CGRect {
        if let placement {
            let bar = placement.barRect(screen: screenFrame, visible: visibleFrame, barHeight: metrics.height)
            // Grows past the screen-side edge too, so the very top (or bottom) row counts.
            return bar.insetBy(dx: -6, dy: -6)
        }
        return NotchGeometry.hotRect(screenFrame: screenFrame, metrics: metrics)
    }

    /// The pointer is over the music controls of the closed island, which take clicks; everything else passes through.
    /// Off-centre there are none: the bar shows what is playing.
    private func overControls(_ point: CGPoint) -> Bool {
        placement == nil && !state.expanded && state.peek.isEmpty
            && NotchGeometry.wingRect(screenFrame: screenFrame, metrics: metrics, width: state.playingWidth).contains(point)
    }

    private var expandedRect: CGRect {
        let size = visibleExpandedSize
        // On a side: the bar and the card beside it (the view publishes the card's size).
        if let placement, placement.isSide {
            return placement.sideOpenRect(
                screen: screenFrame, visible: visibleFrame,
                cardSize: CGSize(width: state.visibleWidth, height: state.visibleHeight)
            ).insetBy(dx: -4, dy: -4)
        }
        if let placement {
            let y = placement.edge == .top ? screenFrame.maxY - size.height : visibleFrame.minY
            return CGRect(x: stripCentreX - size.width / 2, y: y, width: size.width, height: size.height).insetBy(dx: -4, dy: -4)
        }
        return NotchGeometry.topCenteredFrame(screenFrame: screenFrame, size: size, centerOffset: metrics.centerOffset).insetBy(
            dx: -4, dy: -4)
    }

    /// The closed pill or bar while it can be dragged; around the notch only with ⌘ held (it opens on hover).
    private var dragRect: CGRect? {
        guard IslandPlacement.canDrag(inNotch: metrics.hasNotch, commandHeld: NSEvent.modifierFlags.contains(.command)), !state.expanded,
            !previewing, !hiddenForFullscreen, panel != nil, flight == nil
        else { return nil }
        if let placement { return placement.barRect(screen: screenFrame, visible: visibleFrame, barHeight: metrics.height) }
        return NotchGeometry.topCenteredFrame(
            screenFrame: screenFrame, size: CGSize(width: metrics.width, height: metrics.height), centerOffset: metrics.centerOffset)
    }

    func mouseMoved(at point: CGPoint) {
        guard !previewing, !isDragging, flight == nil, !hiddenForFullscreen else { return }
        // The panel is always max size, so only catch clicks over the visible island, the music controls and the bar that
        // can be dragged; everywhere else passes through. Also with hover off: an island opened by the shortcut must not
        // take the clicks around it.
        let overControls = overControls(point)
        let overDrag = dragRect?.contains(point) == true
        panel?.ignoresMouseEvents = !(overControls || overDrag || state.expanded && expandedRect.contains(point))
        guard Settings.expandOnHover, !overControls else {
            cancelHoverOpen()
            return
        }
        if state.expanded {
            if pinned || state.editingLayout || expandedRect.contains(point) || hotRect.contains(point) {
                cancelCollapse()
            } else {
                scheduleCollapse()
            }
        } else if hotRect.contains(point) {
            switch IslandPlacement.hoverOpen(inNotch: metrics.hasNotch, commandHeld: NSEvent.modifierFlags.contains(.command)) {
            case .now: setExpanded(true, reason: "hover")
            case .afterRest: scheduleHoverOpen()
            case .never: cancelHoverOpen()
            }
        } else {
            cancelHoverOpen()
        }
    }

    /// Every movement over the bar restarts the wait: it opens `hoverDelay` after the pointer stops, not after it entered.
    private func scheduleHoverOpen() {
        restingHover.moved(at: Date())
        hoverWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.hoverWork = nil
                // A button held down is the start of a drag, not a hover.
                guard self.restingHover.isResting(at: Date()), !self.isDragging, self.flight == nil, NSEvent.pressedMouseButtons == 0,
                    self.hotRect.contains(NSEvent.mouseLocation)
                else { return }
                self.restingHover.reset()
                self.setExpanded(true, reason: "hover")
            }
        }
        hoverWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.hoverDelay, execute: work)
    }

    private func cancelHoverOpen() {
        restingHover.reset()
        hoverWork?.cancel()
        hoverWork = nil
    }

    // MARK: Drag

    /// Dragging moves the whole panel. Letting go picks the edge it is headed for, rebuilds the island there (`update`)
    /// and flies it home from where it was. A click opens it.
    private func handleDrag(_ event: IslandDragEvent) {
        switch event {
        case .moved(let delta, let centre):
            if !isDragging { pickUp() }
            movePanel(by: delta)
            stretch(towards: delta)
            hint(from: centre)
        case .ended(let centre):
            drop(at: centre)
        case .click:
            cancelHoverOpen()
            setExpanded(true, reason: "clique")
        }
    }

    private var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    private var screen: NSScreen? { NSScreen.screens.first { $0.stableID == screenID } }

    private func pickUp() {
        isDragging = true
        cancelHoverOpen()
        peekWork?.cancel()
        state.peek = []
        lastDragDelta = .zero
        lastDragTime = Date()
        dragVelocity = .zero
        hintedEdge = nil
        withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.7)) {
            state.lifted = true
            if !reduceMotion { state.lift = Self.liftScale }
        }
    }

    /// Where the island would settle if it were let go with its centre at `centre`, at the speed it has now.
    private func target(from centre: CGPoint, on screen: NSScreen) -> IslandPlacement? {
        // A debug placement is never left.
        if let fixed = IslandOverrides.placement { return fixed }
        return IslandPlacement.snap(
            dropCentre: LiquidDrag.projected(centre, velocity: dragVelocity), screen: screenFrame, visible: visibleFrame,
            notch: IslandController.notchRect(for: screen))
    }

    /// Outlines the place it would settle, with a tap on the trackpad when that moves to another edge.
    private func hint(from centre: CGPoint) {
        guard let screen else { return }
        let target = target(from: centre, on: screen)
        dropHint.show(IslandController.closedRect(at: target, on: screen), edge: target?.edge, on: screen, reduceMotion: reduceMotion)
        if let hintedEdge, hintedEdge != target?.edge {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
        hintedEdge = .some(target?.edge)
    }

    private func drop(at centre: CGPoint) {
        dropHint.hide()
        liquidSettleWork?.cancel()
        isDragging = false
        // The rebuilt panel may now cover the pointer: stay click-through until the next movement says otherwise.
        panel?.ignoresMouseEvents = true
        guard let screen else { settle(); return }
        let target = target(from: centre, on: screen)
        let old = IslandController.closedRect(at: placement, on: screen), new = IslandController.closedRect(at: target, on: screen)
        ErrorLog.record("Ilha", "arrastada para \(target?.label ?? "o centro") ecrã=\(screenID)")
        if !reduceMotion {
            arrival = CGVector(dx: centre.x - new.midX, dy: centre.y - new.midY)
            withTransaction(Transaction(animation: nil)) {
                // It starts as the shape it had in the hand.
                state.arriving = old.size != new.size
                state.shape = old.size
            }
        }
        // Saving it brings the controller back through `update`, which builds the island at the new place, `arrival` away.
        if IslandOverrides.placement == nil { Settings.setPlacement(target, forScreen: screenID) }
        guard !reduceMotion else { settle(); return }
        fly(to: target?.edge, size: new.size)
    }

    /// Springs the panel home from `arrival`, carrying on the speed of the gesture, while the island takes its new shape.
    private func fly(to edge: IslandPlacement.Edge?, size: CGSize) {
        guard let panel else { settle(); return }
        let spring = SpringFlight(from: arrival, velocity: dragVelocity)
        var landed = false
        flight?.stop()
        flight = DisplayTicker(window: panel) { [weak self] time in
            guard let self else { return }
            if time == 0 {
                // Not before the first frame: the new island has to be drawn in its old shape once, to change from it.
                withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                    self.state.shape = size
                    self.state.lift = 1
                    self.state.stretch = 0
                }
            }
            // The numbers come back once the shape is as good as done.
            if self.state.arriving, time > 0.34 { withAnimation(.easeOut(duration: 0.22)) { self.state.arriving = false } }
            let offset = spring.offset(at: time)
            if !landed, hypot(offset.dx, offset.dy) < Self.landingDistance {
                landed = true
                let before = spring.offset(at: time - 0.016)
                self.land(on: edge, speed: hypot(offset.dx - before.dx, offset.dy - before.dy) / 0.016)
            }
            if spring.isSettled(at: time) { self.settle() } else { self.movePanel(by: offset) }
        }
    }
    /// Close enough to the edge to count as touching it.
    private static let landingDistance: CGFloat = 14

    /// It touches the edge: the corners there square off, and it gives a little with the speed it still had.
    private func land(on edge: IslandPlacement.Edge?, speed: CGFloat) {
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.9)) { state.lifted = false }
        withAnimation(.easeOut(duration: 0.09)) {
            state.stretch = LiquidDrag.landing(on: edge, speed: speed)
        } completion: { [weak self] in
            withAnimation(.spring(response: 0.38, dampingFraction: 0.62)) { self?.state.stretch = 0 }
        }
    }

    /// At home and at rest, whichever way it got there.
    private func settle() {
        endFlight()
        arrival = .zero
        movePanel(by: .zero)
        if state.lifted { state.lifted = false }
        if state.arriving { state.arriving = false }
        if state.lift != 1 { state.lift = 1 }
        if reduceMotion { state.stretch = 0 }
    }

    private func endFlight() {
        flight?.stop()
        flight = nil
    }

    /// Stretches the island along the drag, more the faster it goes, and lets it spring back when the pointer stops.
    private func stretch(towards delta: CGVector) {
        let now = Date()
        let sample = LiquidDrag.velocity(delta: delta, previous: lastDragDelta, interval: now.timeIntervalSince(lastDragTime))
        lastDragDelta = delta
        lastDragTime = now
        dragVelocity = LiquidDrag.smoothed(dragVelocity, sample)
        if !reduceMotion {
            withAnimation(.interactiveSpring(response: 0.22, dampingFraction: 0.86)) {
                state.stretch = LiquidDrag.stretch(velocity: dragVelocity)
            }
        }
        liquidSettleWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                // At rest, letting go now drops it right here.
                self.dragVelocity = .zero
                withAnimation(.spring(response: 0.36, dampingFraction: 0.68)) { self.state.stretch = 0 }
            }
        }
        liquidSettleWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    /// With `DR_ISLAND_TRACE_ISLAND=1`, one line per open/close in errors.log, so an island that stays open leaves the
    /// reason behind. Off by default: on every hover it buried the real errors.
    private static let tracesTransitions = ProcessInfo.processInfo.environment["DR_ISLAND_TRACE_ISLAND"] == "1"

    private func logTransition(_ expanded: Bool, reason: String) {
        guard Self.tracesTransitions else { return }
        let point = NSEvent.mouseLocation
        var text =
            "\(expanded ? "abre" : "fecha") motivo=\(reason) rato=(\(Int(point.x)),\(Int(point.y))) pinned=\(pinned) briefingPinned=\(briefingPinned)"
        text += " dentro=\(expandedRect.contains(point)) quente=\(hotRect.contains(point)) fechoAgendado=\(collapseWork != nil)"
        text += " visivel=\(Int(visibleExpandedSize.width))x\(Int(visibleExpandedSize.height))"
        if expanded {
            expandedAt = Date()
        } else if let at = expandedAt {
            text += " aberta=\(String(format: "%.1f", Date().timeIntervalSince(at)))s"; expandedAt = nil
        }
        ErrorLog.record("Ilha", text)
    }

    private func scheduleCollapse() {
        guard collapseWork == nil else { return }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.collapseWork = nil
                let point = NSEvent.mouseLocation
                if !self.state.editingLayout, !self.expandedRect.contains(point), !self.hotRect.contains(point) {
                    self.setExpanded(false, reason: "rato-fora")
                }
            }
        }
        collapseWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Settings.collapseDelay, execute: work)
    }

    private func cancelCollapse() {
        collapseWork?.cancel()
        collapseWork = nil
    }

    private func setExpanded(_ expanded: Bool, reason: String) {
        guard state.expanded != expanded else { return }
        logTransition(expanded, reason: reason)
        if !expanded {
            pinned = false; briefingPinned = false; state.editingLayout = false
            noticeWork?.cancel(); state.openNotice = []
        }
        cancelCollapse()
        if expanded { peekWork?.cancel(); state.peek = [] }
        state.expanded = expanded
        // Only now that the island counts as closed: this writes a preference, and every preference change comes straight
        // back through `collapseIfHoverDisabled`, which would close it again, and again, until the app crashed.
        if !expanded { Briefing.markSeen() }
        musicStore.setIslandOpen(expanded, id: ObjectIdentifier(self))
        panel?.ignoresMouseEvents = !expanded
        if !expanded {
            // Let the closing animation finish before the lists fold back to their short form.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, !self.state.expanded else { return }
                    self.showHeldPeek()
                    self.state.expandedPRGroups = [:]
                    self.state.showAllJira = false
                    self.state.expandedSprintLists = []
                    self.state.showAllApprovals = false
                    self.state.expandedBacklog = []
                    self.state.page = .overview
                    self.state.pageProgress = 0
                }
            }
        }
    }
}
