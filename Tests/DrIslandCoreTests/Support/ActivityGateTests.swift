import Foundation
import Testing

@testable import DrIslandCore

@MainActor
@Suite struct ActivityGateTests {
    /// Runs `sleep` in a task and reports whether it ended within `within` seconds.
    private func ends(
        _ gate: ActivityGate, sleeping seconds: TimeInterval, within: TimeInterval,
        meanwhile: @MainActor () async -> Void = {}
    ) async -> Bool {
        var done = false
        let task = Task {
            await gate.sleep(for: seconds); done = true
        }
        await meanwhile()
        let deadline = Date().addingTimeInterval(within)
        while !done && Date() < deadline { try? await Task.sleep(for: .milliseconds(10)) }
        let ended = done
        task.cancel()
        await task.value
        return ended
    }

    @Test func sleepEndsOnTimeWhileActive() async {
        let gate = ActivityGate(resumeDelay: 0)
        #expect(gate.isActive)
        #expect(await ends(gate, sleeping: 0.05, within: 1))
        #expect(gate.pendingCount == 0)
    }

    @Test func sleepDoesNotEndWhileScreensSleepOrLocked() async {
        let gate = ActivityGate(resumeDelay: 0)
        gate.setScreensAsleep(true)
        #expect(!(await ends(gate, sleeping: 0.02, within: 0.2)))
        gate.setScreensAsleep(false)
        gate.setLocked(true)
        #expect(!gate.isActive)
        #expect(!(await ends(gate, sleeping: 0.02, within: 0.2)))
    }

    @Test func becomingActiveEndsEveryWaitEarly() async {
        let gate = ActivityGate(resumeDelay: 0)
        var resumes = 0
        gate.onResume { resumes += 1 }
        let ended = await ends(gate, sleeping: 3600, within: 1) {
            gate.setLocked(true)
            try? await Task.sleep(for: .milliseconds(30))
            gate.setLocked(false)
        }
        #expect(ended)
        #expect(resumes == 1)
        #expect(gate.pendingCount == 0)
    }

    @Test func goingInactiveAgainBeforeTheDelayKeepsWaiting() async {
        let gate = ActivityGate(resumeDelay: 0.1)
        var resumes = 0
        gate.onResume { resumes += 1 }
        let ended = await ends(gate, sleeping: 3600, within: 0.4) {
            gate.setScreensAsleep(true)
            gate.setScreensAsleep(false)
            gate.setScreensAsleep(true)
        }
        #expect(!ended)
        #expect(resumes == 0)
    }

    @Test func waitUntilActiveReturnsAtOnceWhenActive() async {
        let gate = ActivityGate(resumeDelay: 0)
        await gate.waitUntilActive()
        #expect(gate.pendingCount == 0)
    }

    @Test func cancellingEndsTheWait() async {
        let gate = ActivityGate(resumeDelay: 0)
        gate.setLocked(true)
        let task = Task { await gate.sleep(for: 3600) }
        try? await Task.sleep(for: .milliseconds(30))
        task.cancel()
        await task.value
        try? await Task.sleep(for: .milliseconds(30))
        #expect(gate.pendingCount == 0)
    }
}
