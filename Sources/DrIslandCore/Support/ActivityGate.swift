import Foundation

/// Whether anyone can see the Mac: the screens are on and the session is unlocked. While it is not, the sources stop
/// reading: their waits between readings do not end until the Mac is active again, and every wait ends shortly after it
/// becomes active, so the data is fresh as soon as the user is back.
@MainActor
public final class ActivityGate {
    public static let shared = ActivityGate()

    /// How long after the Mac becomes active before the paused waits end (the network needs a moment after a wake).
    public let resumeDelay: TimeInterval

    public private(set) var screensAsleep = false
    public private(set) var locked = false
    public var isActive: Bool { !screensAsleep && !locked }

    private struct Waiter {
        let continuation: CheckedContinuation<Void, Never>
        var timer: Task<Void, Never>?
    }
    private var waiters: [UUID: Waiter] = [:]
    private var resume: Task<Void, Never>?
    private var resumeHandlers: [@MainActor () -> Void] = []

    public init(resumeDelay: TimeInterval = 3) {
        self.resumeDelay = resumeDelay
    }

    public func setScreensAsleep(_ asleep: Bool) { update { $0.screensAsleep = asleep } }
    public func setLocked(_ locked: Bool) { update { $0.locked = locked } }

    /// Called each time the Mac becomes active again (after `resumeDelay`), for sources with their own way of waiting.
    public func onResume(_ handler: @escaping @MainActor () -> Void) { resumeHandlers.append(handler) }

    /// Waits `seconds`; while the Mac is inactive the wait does not end, and it ends early once the Mac becomes active.
    /// Cancelling the calling task ends it at once.
    public func sleep(for seconds: TimeInterval) async {
        let id = UUID()
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                guard !Task.isCancelled else { continuation.resume(); return }
                var waiter = Waiter(continuation: continuation)
                waiter.timer = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(max(0, seconds)))
                    guard !Task.isCancelled else { return }
                    self?.timerFired(id)
                }
                waiters[id] = waiter
            }
        } onCancel: {
            Task { @MainActor [weak self] in self?.finish(id) }
        }
    }

    /// Waits while the Mac is inactive; returns at once when it is active.
    public func waitUntilActive() async {
        guard !isActive else { return }
        await sleep(for: 0)
    }

    /// Waits still sleeping (for tests).
    var pendingCount: Int { waiters.count }

    private func update(_ change: (ActivityGate) -> Void) {
        let wasActive = isActive
        change(self)
        if wasActive && !isActive {
            resume?.cancel()
            resume = nil
        } else if !wasActive && isActive {
            resume?.cancel()
            let delay = resumeDelay
            resume = Task { [weak self] in
                if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
                guard !Task.isCancelled, let self, self.isActive else { return }
                self.resumed()
            }
        }
    }

    private func resumed() {
        resume = nil
        for id in Array(waiters.keys) { finish(id) }
        for handler in resumeHandlers { handler() }
    }

    private func timerFired(_ id: UUID) {
        // While inactive the wait stays parked; `resumed()` ends it.
        if isActive { finish(id) }
    }

    private func finish(_ id: UUID) {
        guard let waiter = waiters.removeValue(forKey: id) else { return }
        waiter.timer?.cancel()
        waiter.continuation.resume()
    }
}
