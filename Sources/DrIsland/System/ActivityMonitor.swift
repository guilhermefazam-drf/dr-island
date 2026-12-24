import AppKit
import DrIslandCore

/// Feeds `ActivityGate` from the system: screens asleep or awake, session locked or unlocked.
@MainActor
final class ActivityMonitor {
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []

    func start(gate: ActivityGate = .shared) {
        guard observers.isEmpty else { return }
        let workspace = NSWorkspace.shared.notificationCenter, distributed = DistributedNotificationCenter.default()
        func watch(_ center: NotificationCenter, _ name: String, _ change: @escaping @MainActor @Sendable () -> Void) {
            let token = center.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { change() }
            }
            observers.append((center, token))
        }
        watch(workspace, NSWorkspace.screensDidSleepNotification.rawValue) { gate.setScreensAsleep(true) }
        watch(workspace, NSWorkspace.screensDidWakeNotification.rawValue) { gate.setScreensAsleep(false) }
        watch(workspace, NSWorkspace.willSleepNotification.rawValue) { gate.setScreensAsleep(true) }
        watch(workspace, NSWorkspace.didWakeNotification.rawValue) {
            gate.setScreensAsleep(false)
            ErrorLog.noteWake()
        }
        watch(distributed, "com.apple.screenIsLocked") { gate.setLocked(true) }
        watch(distributed, "com.apple.screenIsUnlocked") { gate.setLocked(false) }
    }
}
