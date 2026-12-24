import DrIslandCore
import Foundation
import Observation

@MainActor
@Observable
final class PullRequestStore {
    enum Status: Equatable {
        case disabled, loading, ok, notInstalled, notAuthenticated, error(String)
    }

    private(set) var snapshot = PullRequestSnapshot()
    private(set) var status: Status = .loading

    /// Changes the user has not seen yet; cleared when the island is closed after being opened. Persisted.
    private(set) var unseen: [PRChange] = []
    /// Bumped whenever a reading brought changes, so views can play their alert.
    private(set) var alertTick = 0
    private(set) var lastChanges: [PRChange] = []

    private static let baselineKey = "prBaseline"
    private static let unseenKey = "prUnseen"
    private static let versionKey = "prBaselineVersion"
    private static let baselineDateKey = "prBaselineDate"
    private static let baselineCutoffsKey = "prBaselineCutoffs"
    private static let maxUnseen = 40

    private let client = GitHubClient()
    /// Fingerprints of the last successful reading, kept in UserDefaults so changes made while the app was closed are noticed.
    private var baseline: [PRFingerprint]?
    /// When `baseline` was read, to tell a PR just opened from one that only entered the list.
    private var baselineDate: Date?
    /// How far back `baseline` reached when the limit cut it (see `PullRequestSnapshot.cutoffs`).
    private var baselineCutoffs: [PullRequest.Role: Date] = [:]
    /// The last good reading since launch; with a failing `status`, how old what is on screen is.
    private(set) var readAt: Date?
    private var loop: Task<Void, Never>?
    private var failures = 0
    /// True while a real fetch runs (not while the source is disabled), for the sync icon.
    private(set) var isRefreshing = false
    private var inFlight = false

    init() {
        let defaults = UserDefaults.standard
        // Version 2 added comments, mentions and merged PRs: older caches lack them, so start over silently.
        if defaults.integer(forKey: Self.versionKey) < 2 {
            defaults.removeObject(forKey: Self.baselineKey)
            defaults.set(2, forKey: Self.versionKey)
        }
        baseline = defaults.data(forKey: Self.baselineKey).flatMap { try? JSONDecoder().decode([PRFingerprint].self, from: $0) }
        baselineDate = defaults.object(forKey: Self.baselineDateKey) as? Date
        for (role, date) in defaults.dictionary(forKey: Self.baselineCutoffsKey) as? [String: Date] ?? [:] {
            if let role = PullRequest.Role(rawValue: role) { baselineCutoffs[role] = date }
        }
        unseen = defaults.data(forKey: Self.unseenKey).flatMap { try? JSONDecoder().decode([PRChange].self, from: $0) } ?? []
    }

    /// Failed readings keep the last list on screen: how old it is.
    var freshness: SourceFreshness {
        let failing: Bool
        switch status {
        case .notInstalled, .notAuthenticated, .error: failing = true
        case .disabled, .loading, .ok: failing = false
        }
        return SourceFreshness(name: "GitHub", failing: failing, readAt: readAt)
    }

    /// Muted PRs never light the attention dot.
    var attention: PullRequest.Attention {
        let mutes = Settings.prMutes
        return status == .ok
            ? (snapshot.authored.filter { !PRMutes.isMuted(prID: $0.id, in: mutes) }.map(\.attention).max() ?? .none) : .none
    }

    /// `DR_ISLAND_DEMO`: made-up pull requests instead of `gh` (see `DemoData`).
    func loadDemo() {
        snapshot = DemoData.pullRequests
        unseen = DemoData.unseen
        status = .ok
    }

    func start() {
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                self.inFlight = true
                let delay = await self.refresh()
                self.inFlight = false
                NotificationCenter.default.post(name: .sourceRefreshed, object: "github", userInfo: ["usable": self.readingUsable])
                await ActivityGate.shared.sleep(for: delay)
            }
        }
    }

    /// The Jira label changed: shows the PRs under the new bar now; the next reading announces what that changes.
    func applySecondReviewKeys(_ keys: Set<String>) {
        let next = snapshot.requiringApprovals(secondReviewKeys: keys)
        if next != snapshot { snapshot = next }
    }

    /// Ignored while a fetch is running: cancelling it midway would leave two fetches racing on the same state.
    /// The last reading can be trusted to hold what changed: it worked, or there is nothing to read (GitHub off, `gh`
    /// missing or logged out). A failure (no network, a timeout) is not.
    private var readingUsable: Bool {
        if case .error = status { return false }
        return status != .loading
    }

    func refreshNow() { guard !inFlight else { return }; start() }

    private func refresh() async -> TimeInterval {
        guard Settings.githubEnabled else {
            status = .disabled
            snapshot = PullRequestSnapshot()
            return 5
        }
        let interval = Settings.githubRefreshSeconds
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let started = Date()
            var fresh = try await client.fetch(Settings.githubOptions).resolvingUnknownConflicts(using: baseline)
            // An empty list that was not empty before is usually the search index hiccuping: ask again before believing it.
            var retries = 0
            while fresh.looksTruncated(comparedTo: baseline), retries < 3 {
                retries += 1
                try? await Task.sleep(for: .seconds(2))
                fresh = try await client.fetch(Settings.githubOptions).resolvingUnknownConflicts(using: baseline)
            }
            // Only a successful reading is compared: a failed one must never look like "every PR was closed".
            // The bar each PR's Jira task asks for (CodeRabbit + 1 person, or + 2 with `2nd_review`), before comparing,
            // so "PR aprovado" is announced against the right bar.
            fresh = fresh.requiringApprovals(secondReviewKeys: JiraStore.secondReviewKeys)
            register(PullRequestDiff.changes(from: baseline, to: fresh, since: baselineDate, cutoffs: baselineCutoffs))
            baseline = PullRequestDiff.fingerprints(of: fresh, keeping: baseline)
            baselineDate = started
            baselineCutoffs = fresh.cutoffs
            saveBaseline()
            snapshot = fresh
            readAt = Date()
            status = .ok
            failures = 0
            return fresh.nextRefresh(after: interval)
        } catch {
            failures += 1
            ErrorLog.record("GitHub", error: error)
            switch error as? GitHubError {
            case .notInstalled: status = .notInstalled
            case .notAuthenticated: status = .notAuthenticated
            case .failed(let message): status = .error(message)
            default: status = .error("Resposta inesperada do GitHub")
            }
            // Keep the last good snapshot visible; retry sooner for fixable setup problems.
            let setupProblem = status == .notInstalled || status == .notAuthenticated
            return setupProblem ? min(interval, 30) : min(interval * pow(2, Double(min(failures - 1, 3))), 900)
        }
    }

    // MARK: Changes

    func markSeen() {
        guard !unseen.isEmpty else { return }
        unseen = []
        saveUnseen()
    }

    /// Fires a sample alert (from the settings window) without touching the cache.
    /// It targets a real PR from the list, so the tag shows on its row, and cycles through the reasons to show each colour.
    func simulateAlert(kind forced: PRChange.Kind? = nil) {
        let kinds: [PRChange.Kind] = [
            .ciFailed, .changesRequested, .codeRabbit, .conflicts, .reviewApproved, .approved, .newComment, .newCommits, .reviewRequested,
        ]
        let kind = forced ?? kinds[sampleIndex % kinds.count]
        if forced == nil { sampleIndex += 1 }
        // A review request is about someone else's PR, so it goes on the first one waiting for my review.
        let target =
            kind == .reviewRequested || kind == .newCommits
            ? snapshot.reviewRequested.first ?? snapshot.authored.first
            : snapshot.authored.first ?? snapshot.reviewRequested.first
        // An approval's title is who approved it, and CodeRabbit's what it did, not the PR's.
        let title: (PullRequest) -> String = { kind == .reviewApproved ? "Ana Silva" : kind == .codeRabbit ? "pediu alterações" : $0.title }
        let sample =
            target.map { PRChange(prID: $0.id, ref: PRFingerprint($0).ref, title: title($0), kind: kind) }
            ?? PRChange(prID: "sample", ref: "#1", title: "PR de exemplo", kind: kind)
        unseen = unseen.filter { $0.prID != sample.prID } + [sample]
        sampleIDs.insert(sample.id)  // saveUnseen leaves it out: a sample on a real PR must never be read back as a real alert
        announce([sample])
        // A sample only demonstrates the alert: left in `unseen` it would keep tagging a real PR ("novo review") until the island is opened and closed.
        let id = sample.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.sampleIDs.contains(id) else { return }  // a real alert with the same id already replaced it
                self.sampleIDs.remove(id)
                self.unseen.removeAll { $0.id == id }
            }
        }
    }
    private var sampleIndex = 0
    private var sampleIDs: Set<String> = []

    /// Every git and Jira alert shares the dot, the peek and the other channels.
    func register(_ detected: [PRChange], record: Bool = true) {
        let mutes = Settings.prMutes
        let changes = detected.filter { Settings.allows($0.kind) && !PRMutes.isMuted(prID: $0.prID, in: mutes) }
        guard !changes.isEmpty else { return }
        let ids = Set(changes.map(\.id))
        sampleIDs.subtract(ids)  // a real alert with the same id replaces the sample
        unseen = Array((unseen.filter { !ids.contains($0.id) } + changes).suffix(Self.maxUnseen))
        saveUnseen()
        if record {
            let log = AlertLog.appending(changes, to: AlertLog.decode(UserDefaults.standard.string(forKey: SettingsKey.alertHistory)))
            UserDefaults.standard.set(AlertLog.encode(log), forKey: SettingsKey.alertHistory)
            NotificationCenter.default.post(name: .alertHistoryChanged, object: nil)
        }
        announce(changes)
    }

    /// Shows something in the mini island only: no history, no unseen dot, no sound or macOS notification.
    func showTransient(_ changes: [PRChange]) {
        lastChanges = changes
        NotificationCenter.default.post(name: .prChangesDetected, object: nil)
    }

    private func announce(_ changes: [PRChange]) {
        lastChanges = changes
        alertTick += 1
        PRAlerts.dispatch(changes)
        NotificationCenter.default.post(name: .prChangesDetected, object: nil)
    }

    private func saveBaseline() {
        UserDefaults.standard.set(baselineDate, forKey: Self.baselineDateKey)
        let cutoffs = Dictionary(uniqueKeysWithValues: baselineCutoffs.map { ($0.key.rawValue, $0.value) })
        UserDefaults.standard.set(cutoffs, forKey: Self.baselineCutoffsKey)
        if let data = try? JSONEncoder().encode(baseline) { UserDefaults.standard.set(data, forKey: Self.baselineKey) }
    }

    private func saveUnseen() {
        let real = unseen.filter { !sampleIDs.contains($0.id) }
        if let data = try? JSONEncoder().encode(real) { UserDefaults.standard.set(data, forKey: Self.unseenKey) }
    }
}
