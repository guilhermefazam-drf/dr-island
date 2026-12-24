import DrIslandCore
import Foundation
import Observation

@MainActor
@Observable
final class JiraStore {
    enum Status: Equatable {
        case disabled, notConfigured, loading, ok, unauthorized, invalidSite, offline, rateLimited, error(Int)
    }

    private(set) var tasks: [JiraTask] = []
    /// Tasks where the user is approver. `approvalsFailed` = the approver JQL was rejected or the call failed.
    private(set) var approvals: [JiraTask] = []
    /// The user's own Jira display name, to tell their tasks from the others' in the approvals block.
    private(set) var myName: String?
    private(set) var approvalsFailed = false
    /// The active sprint (nil when there is none or the "Sprint" block is off). Read apart from the tasks, so a failure keeps the last one.
    private(set) var sprints: [SprintInfo] = []
    /// The active sprint's tasks that are or were the user's, so a task keeps showing after it changes owner.
    private(set) var sprintTasks: [JiraTask] = []
    private var sprintField: String?
    /// The story points field's id (nil when the site has none); read with the Sprint field, once per run.
    private var pointsField: String?
    /// The board's Rank field's id (nil when the site has none), for «Ordem do board»; read with the other fields.
    private var rankField: String?
    private var fieldsRead = false
    /// The team backlog grouped by future sprint ("Backlog" block). `backlogTruncated` = more tasks than were read;
    /// `backlogFailed` = the last reading failed (the last good groups stay).
    private(set) var backlog: [BacklogGroup] = []
    private(set) var backlogTruncated = false
    private(set) var backlogFailed = false
    private(set) var status: Status = .loading
    /// The last good reading since launch; with a failing `status`, how old what is on screen is.
    private(set) var readAt: Date?
    /// Failed readings keep the last tasks on screen: how old they are.
    var freshness: SourceFreshness {
        let failing: Bool
        switch status {
        case .unauthorized, .invalidSite, .offline, .rateLimited, .error: failing = true
        case .disabled, .notConfigured, .loading, .ok: failing = false
        }
        return SourceFreshness(name: "Jira", failing: failing, readAt: readAt)
    }

    private let client = JiraClient()
    private var loop: Task<Void, Never>?
    private var failures = 0
    /// True while a real fetch runs (not while the source is disabled), for the sync icon.
    private(set) var isRefreshing = false
    private var inFlight = false
    private var cachedToken: String?
    /// Called with Jira changes (new task, status, comments) after a successful reading.
    var onAlert: (([PRChange]) -> Void)?
    /// Called with the keys of the tasks labelled `2nd_review` each time they are read, so the PRs get their approval bar.
    var onSecondReviewKeys: ((Set<String>) -> Void)?
    /// The last keys read, kept across launches: a PR read before Jira must not look approved with one person too few.
    static var secondReviewKeys: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "jiraSecondReviewKeys") ?? [])
    }
    private static let baselineKey = "jiraBaseline"
    private static let approvalsBaselineKey = "jiraApprovalsBaseline"
    private var approvalsBaseline: [JiraFingerprint]? = UserDefaults.standard.data(forKey: JiraStore.approvalsBaselineKey)
        .flatMap { try? JSONDecoder().decode([JiraFingerprint].self, from: $0) }
    private var baseline: [JiraFingerprint]? = UserDefaults.standard.data(forKey: JiraStore.baselineKey)
        .flatMap { try? JSONDecoder().decode([JiraFingerprint].self, from: $0) }
    private static let baselineCutKey = "jiraBaselineCutAt"
    private static let approvalsCutKey = "jiraApprovalsBaselineCutAt"
    /// When each baseline was read, if that reading was cut at the user's limit (`JiraDiff.changes`).
    private var baselineCutAt = UserDefaults.standard.object(forKey: JiraStore.baselineCutKey) as? Date
    private var approvalsCutAt = UserDefaults.standard.object(forKey: JiraStore.approvalsCutKey) as? Date
    private var observer: NSObjectProtocol?

    init() {
        observer = NotificationCenter.default.addObserver(forName: .jiraTokenChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.cachedToken = nil
                self?.fieldsRead = false  // another site may have other field ids
                self?.refreshNow()
            }
        }
    }

    /// `DR_ISLAND_DEMO`: made-up tasks, sprint and backlog instead of Jira (see `DemoData`).
    func loadDemo() {
        myName = "Eu"
        tasks = DemoData.tasks
        approvals = DemoData.approvals
        sprints = [DemoData.sprint()]
        sprintTasks = DemoData.tasks
        backlog = DemoData.backlog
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
                NotificationCenter.default.post(name: .sourceRefreshed, object: "jira", userInfo: ["usable": self.readingUsable])
                await ActivityGate.shared.sleep(for: delay)
            }
        }
    }

    /// Ignored while a fetch is running: cancelling it midway would leave two fetches racing on the same state.
    func refreshNow() { guard !inFlight else { return }; forceNext = true; start() }
    /// «Atualizar agora» reads once even while nothing uses Jira.
    private var forceNext = false
    private static let idleCheck: TimeInterval = 15
    /// Not read because nothing uses Jira (`Settings.jiraNeeded`).
    private var idle = false
    /// The last reading can be trusted to hold what changed: it worked, or there is nothing to read (Jira off, not set
    /// up, refused or unused). No network, a rate limit or a server error is not.
    private var readingUsable: Bool {
        if idle { return true }
        switch status {
        case .ok, .disabled, .notConfigured, .unauthorized, .invalidSite: return true
        case .loading, .offline, .rateLimited, .error: return false
        }
    }

    /// Reads the Keychain once and keeps the token in memory, so a locked or prompting Keychain is not hit every cycle.
    /// The read runs off the main thread: a slow or prompting Keychain froze the whole island for seconds.
    private func token() async -> String {
        if let cachedToken { return cachedToken }
        let account = Settings.jiraTokenAccount
        let value = await Task.detached(priority: .userInitiated) { SecretStore.read(account: account) ?? "" }.value
        if !value.isEmpty { cachedToken = value }
        return value
    }

    /// The tasks with `2nd_review` (two people must approve their PRs). A failure keeps the last keys read.
    private func refreshSecondReview(_ config: JiraConfig) async {
        do {
            let keys = try await client.fetchKeys(config, jql: ApprovalRule.secondReviewJQL)
            UserDefaults.standard.set(keys.sorted(), forKey: "jiraSecondReviewKeys")
            onSecondReviewKeys?(keys)
        } catch {
            ErrorLog.record("Jira", "Label \(ApprovalRule.secondReviewLabel): \(error)")
        }
    }

    /// Independent of the main reading: a bad approver JQL must not hide the user's own tasks.
    private func refreshApprovals(_ config: JiraConfig) async {
        guard Settings.jiraApproverEnabled else {
            approvals = []
            approvalsFailed = false
            return
        }
        do {
            if Settings.showSprint, sprintField == nil { sprintField = try? await client.sprintFieldID(config) }
            let started = Date()
            let fresh = try await client.fetchApprovals(
                config, sprintField: Settings.showSprint ? sprintField : nil, pointsField: pointsField, rankField: rankField)
            // Same diff as the user's own tasks; a task already announced there is not announced twice.
            let own = Set(tasks.map(\.key))
            let changes = JiraDiff.changes(from: approvalsBaseline, to: fresh, me: myName, cutAt: approvalsCutAt).filter {
                !own.contains($0.ref)
            }
            approvalsCutAt = fresh.count >= ListLimit.clamped(config.maxResults) ? started : nil
            approvalsBaseline = JiraDiff.fingerprints(of: fresh, me: myName, keeping: approvalsCutAt == nil ? nil : approvalsBaseline)
            UserDefaults.standard.set(approvalsCutAt, forKey: Self.approvalsCutKey)
            if let data = try? JSONEncoder().encode(approvalsBaseline) {
                UserDefaults.standard.set(data, forKey: Self.approvalsBaselineKey)
            }
            if !changes.isEmpty { onAlert?(changes) }
            approvals = fresh
            approvalsFailed = false
        } catch {
            approvalsFailed = true  // keep the last good list
            ErrorLog.record("Jira", "Aprovações: \(error)")
        }
    }

    /// Independent of the main reading, as the approvals. Needs the Sprint field to split by sprint; without it all is "Backlog".
    private func refreshBacklog(_ config: JiraConfig) async {
        if Settings.jiraBacklogEnabled, sprintField == nil { sprintField = try? await client.sprintFieldID(config) }
        guard Settings.jiraBacklogEnabled,
            let jql = Settings.jiraBacklogJQL(guessedProject: Backlog.guessProject(from: tasks.map(\.key)), sprintField: sprintField)
        else {
            backlog = []
            backlogFailed = false
            return
        }
        do {
            let result = try await client.fetchBacklog(config, jql: jql, sprintField: sprintField)
            backlog = result.groups
            backlogTruncated = result.truncated
            backlogFailed = false
        } catch {
            backlogFailed = true
            ErrorLog.record("Jira", "Backlog: \(error)")
        }
    }

    private func refreshSprintTasks(_ config: JiraConfig) async {
        guard Settings.showSprint else { sprintTasks = []; return }
        do {
            sprintTasks = try await client.fetchSprintTasks(
                config, field: sprintField, sprintIDs: sprints.compactMap(\.id), pointsField: pointsField, rankField: rankField)
        } catch { ErrorLog.record("Jira", "Tasks da sprint: \(error)") }  // keep the last list
    }

    private func refreshSprint(_ config: JiraConfig) async {
        guard Settings.showSprint else { sprints = []; return }
        do {
            let result = try await client.fetchActiveSprints(config, field: sprintField, boards: Settings.jiraSprintBoards)
            sprintField = result.field
            sprints = result.sprints
        } catch {
            ErrorLog.record("Jira", "Sprint: \(error)")  // keep the last sprints
        }
    }

    private func refresh() async -> TimeInterval {
        guard Settings.jiraEnabled else {
            status = .disabled
            tasks = []
            approvals = []
            sprints = []
            sprintTasks = []
            backlog = []
            return 5
        }
        // Nothing shows or alerts on Jira: keep what was read and check again shortly, without a request, so it
        // resumes within seconds once a Jira card, the Bento style or the Jira alerts come back.
        guard Settings.jiraNeeded || forceNext else { idle = true; return Self.idleCheck }
        idle = false
        forceNext = false
        let interval = Settings.jiraRefreshSeconds
        let config = Settings.jiraConfig(token: await token())
        guard config.isComplete else {
            status = .notConfigured
            tasks = []
            approvals = []
            sprints = []
            sprintTasks = []
            backlog = []
            return 10
        }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            if myName == nil { myName = try? await client.myself(config) }
            if !fieldsRead, let ids = try? await client.fetchFieldIDs(config) {
                // One read of the site's fields gives both: the Sprint field and the story points.
                if sprintField == nil { sprintField = ids.sprint }
                pointsField = ids.points?.id
                rankField = ids.rank
                fieldsRead = true
            }
            let started = Date()
            let fresh = try await client.fetchTasks(config, pointsField: pointsField, rankField: rankField)
            // Only a successful reading is compared, as with PRs.
            let changes = JiraDiff.changes(from: baseline, to: fresh, me: myName, cutAt: baselineCutAt)
            baselineCutAt = fresh.count >= ListLimit.clamped(config.maxResults) ? started : nil
            baseline = JiraDiff.fingerprints(of: fresh, me: myName, keeping: baselineCutAt == nil ? nil : baseline)
            UserDefaults.standard.set(baselineCutAt, forKey: Self.baselineCutKey)
            if let data = try? JSONEncoder().encode(baseline) { UserDefaults.standard.set(data, forKey: Self.baselineKey) }
            if !changes.isEmpty { onAlert?(changes) }
            tasks = fresh
            await refreshApprovals(config)
            await refreshSprint(config)
            await refreshSprintTasks(config)
            await refreshBacklog(config)
            await refreshSecondReview(config)
            readAt = Date()
            status = .ok
            failures = 0
            return interval
        } catch {
            failures += 1
            ErrorLog.record("Jira", error: error)
            switch error as? JiraError {
            case .unauthorized: status = .unauthorized; cachedToken = nil
            case .invalidSite: status = .invalidSite
            case .rateLimited: status = .rateLimited
            case .http(let code): status = .error(code)
            case .notConfigured: status = .notConfigured
            default: status = .offline
            }
            // Keep the last good tasks visible; back off on repeated failures.
            return min(interval * pow(2, Double(min(failures - 1, 3))), 900)
        }
    }
}
