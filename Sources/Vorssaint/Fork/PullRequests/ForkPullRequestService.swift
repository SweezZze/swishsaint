// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Combine
import Foundation

/// Follows the app's pull requests on GitHub: their checks, then the build
/// that ships them. Only ever reads, and only while the island shows them.
/// The account is the one `gh` is signed in with on this Mac; its token
/// stays in memory and goes to api.github.com alone. Without it the same
/// public pages are read, less often. Main thread.
final class ForkPullRequestService: ObservableObject {
    static let shared = ForkPullRequestService()

    @Published private(set) var items: [ForkPullRequestItem] = []
    @Published private(set) var login: String?
    /// The last refresh did not reach GitHub: `items` is what was known.
    @Published private(set) var isStale = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?

    private var client = ForkPullRequestClient()
    private var timer: Timer?
    private var task: Task<Void, Never>?
    /// What an answer must still match to be kept: the switch or the scope
    /// moved while it was on its way.
    private var generation = 0
    private var lastAttempt: Date?
    /// What shows them now: the page, the strip.
    private var pages = 0

    private init() {}

    var isEnabled: Bool { UserDefaults.standard.bool(forKey: ForkDefaultsKey.pullRequestsEnabled) }

    /// The switch moved: off, nothing stays, not even the token.
    func sync() {
        precondition(Thread.isMainThread)
        if isEnabled { refreshIfDue() } else {
            forget()
            client = ForkPullRequestClient()
            login = nil
        }
        ForkPullRequestCard.refreshIsland()
    }

    func pageDidAppear() {
        pages += 1
        refreshIfDue()
    }

    func pageDidDisappear() {
        pages = max(0, pages - 1)
        guard pages == 0 else { return }
        timer?.invalidate()
        timer = nil
    }

    /// Asked for by hand, with an account only: one refresh takes about ten
    /// of the sixty anonymous calls GitHub allows in an hour.
    func refreshNow() {
        guard pages > 0, login != nil, lastAttempt.map({ Date().timeIntervalSince($0) >= 3 }) ?? true else { return }
        refresh()
    }

    /// Whose to follow changed: what is shown is no longer the answer.
    func scopeDidChange() {
        forget()
        ForkPullRequestCard.refreshIsland()
        refreshIfDue()
    }

    private func forget() {
        generation += 1
        task?.cancel()
        task = nil
        timer?.invalidate()
        timer = nil
        isRefreshing = false
        isStale = false
        lastUpdated = nil
        lastAttempt = nil
        items = []
    }

    private var interval: TimeInterval {
        ForkPullRequestRules.interval(authenticated: client.token != nil, items: items, failing: isStale)
    }

    /// Opening the page again and again must not ask GitHub each time.
    private func refreshIfDue() {
        guard isEnabled, pages > 0, !isRefreshing else { return }
        let wait = lastAttempt.map { min(interval, client.token == nil ? interval : 15) - Date().timeIntervalSince($0) } ?? 0
        if wait <= 0 { refresh() } else { schedule(after: wait) }
    }

    private func schedule(after delay: TimeInterval) {
        timer?.invalidate()
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.refresh() }
        timer.tolerance = delay / 10
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func refresh() {
        guard isEnabled, !isRefreshing else { return }
        timer?.invalidate()
        timer = nil
        isRefreshing = true
        lastAttempt = Date()
        let scope = ForkPullRequestScope(stored: UserDefaults.standard.string(forKey: ForkDefaultsKey.pullRequestsScope))
        let (generation, client) = (generation, client)
        task = Task.detached(priority: .utility) { [weak self] in
            var client = client
            let result: [ForkPullRequestItem]?
            do { result = try await client.load(scope: scope) } catch { result = nil }
            let finished = client
            await MainActor.run { [weak self] in
                guard let self, self.generation == generation else { return }
                self.finish(result, client: finished)
            }
        }
    }

    private func finish(_ loaded: [ForkPullRequestItem]?, client: ForkPullRequestClient) {
        self.client = client
        task = nil
        isRefreshing = false
        isStale = loaded == nil
        if login != client.login { login = client.login }
        if let loaded {
            let resized = min(loaded.count, ForkPullRequestRules.maximumRows) != min(items.count, ForkPullRequestRules.maximumRows)
            lastUpdated = Date()
            items = ForkPullRequestRules.sorted(loaded, now: Date())
            if resized { ForkPullRequestCard.refreshIsland() }
        }
        if pages > 0 { schedule(after: interval) }
    }
}

/// The calls of one refresh, and what is worth keeping from one to the next.
struct ForkPullRequestClient: Sendable {
    private(set) var token: String?
    private(set) var login: String?
    private var durations: [String: TimeInterval]?
    /// Failed checks already looked into: whether GitHub lacked a machine.
    private var noMachine: [Int: Bool] = [:]

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    private enum Failure: Error { case status(Int) }

    mutating func load(scope: ForkPullRequestScope) async throws -> [ForkPullRequestItem] {
        if token == nil { token = Self.readToken() }
        if token != nil, login == nil {
            do {
                let user: ForkPullRequestAPI.User = try await get(absolute: "user")
                login = user.login
            } catch Failure.status(401) {
                // Signed out since: go on without an account.
                token = nil
            }
        }
        do { return try await items(scope: scope) } catch Failure.status(401) {
            token = nil
            login = nil
            throw Failure.status(401)
        }
    }

    private mutating func items(scope: ForkPullRequestScope) async throws -> [ForkPullRequestItem] {
        let now = Date()
        let login = login
        let reader = self
        async let openPulls: [ForkPullRequestAPI.Pull] = reader.get("pulls?state=open&per_page=30")
        async let closedPulls: [ForkPullRequestAPI.Pull] = reader.get("pulls?state=closed&sort=updated&direction=desc&per_page=40")
        let (open, closed) = try await (openPulls, closedPulls)
        if durations == nil, let passed = closed.first(where: { $0.mergedAt != nil }) {
            // Only the estimates depend on it: without them the usual length stands in.
            durations = (try? await checks(of: passed)).map(ForkPullRequestRules.durations)
        }
        let followed = open.filter { ForkPullRequestRules.follows($0, scope: scope, login: login) }
            .prefix(token == nil ? 3 : 10)
        let checks = try await withThrowingTaskGroup(of: (Int, [ForkPullRequestAPI.Check]).self) { group in
            for pull in followed { group.addTask { (pull.number, try await reader.checks(of: pull)) } }
            return try await group.reduce(into: [:]) { $0[$1.0] = $1.1 }
        }
        var items: [ForkPullRequestItem] = []
        for pull in followed {
            items.append(try await item(open: pull, checks: checks[pull.number] ?? [], now: now))
        }
        let merged = closed.filter { $0.mergedAt != nil && ForkPullRequestRules.follows($0, scope: scope, login: login) }
            .sorted { ($0.mergedAt ?? .distantPast) > ($1.mergedAt ?? .distantPast) }
            .prefix(ForkPullRequestRules.mergedShown)
        if !merged.isEmpty { items += try await self.items(merged: Array(merged), now: now) }
        return items
    }

    private mutating func item(open pull: ForkPullRequestAPI.Pull, checks: [ForkPullRequestAPI.Check],
                               now: Date) async throws -> ForkPullRequestItem {
        var pull = pull
        let checks = ForkPullRequestRules.latest(checks)
        var withoutMachine: Set<Int> = []
        for check in checks where check.failed && (check.output?.annotationsCount ?? 0) > 0 {
            if noMachine[check.id] == nil {
                let notes: [ForkPullRequestAPI.Annotation] = try await get("check-runs/\(check.id)/annotations")
                noMachine[check.id] = ForkPullRequestRules.isNoMachine(notes.compactMap(\.message))
            }
            if noMachine[check.id] == true { withoutMachine.insert(check.id) }
        }
        // Green checks say nothing of a conflict with `main`.
        if !checks.isEmpty, checks.allSatisfy({ $0.isCompleted && !$0.failed }) {
            pull = try await get("pulls/\(pull.number)")
        }
        let stage = ForkPullRequestRules.openStage(pull: pull, checks: checks, noMachine: withoutMachine,
                                                   durations: durations ?? [:], now: now)
        return ForkPullRequestItem(number: pull.number, title: pull.title, author: pull.user?.login ?? "",
                                   url: pull.htmlUrl, stage: stage,
                                   changedAt: ForkPullRequestRules.changedAt(pull: pull, checks: checks),
                                   checks: ForkPullRequestRules.progress(checks))
    }

    private func items(merged: [ForkPullRequestAPI.Pull], now: Date) async throws -> [ForkPullRequestItem] {
        async let runsAnswer: ForkPullRequestAPI.Runs = get(
            "actions/workflows/\(ForkPullRequestRules.releaseWorkflow)/runs?branch=main&per_page=30")
        async let releasesAnswer: [ForkPullRequestAPI.Release] = get("releases?per_page=30")
        let (runs, releases) = try await (runsAnswer, releasesAnswer)
        let info = Bundle.main.infoDictionary
        let current = ForkUpdateSupport.repository(info: info) == nil ? nil : ForkUpdateSupport.currentBuild(info: info)
        var jobs: [Int: [ForkPullRequestAPI.Job]] = [:]
        var items: [ForkPullRequestItem] = []
        for pull in merged {
            guard let mergedAt = pull.mergedAt else { continue }
            let covering = ForkPullRequestRules.covering(mergedAt: mergedAt, runs: runs.workflowRuns)
            let active = ForkPullRequestRules.activeRun(covering)
            if let active, jobs[active.id] == nil {
                let answer: ForkPullRequestAPI.Jobs = try await get("actions/runs/\(active.id)/jobs")
                jobs[active.id] = answer.jobs
            }
            let stage = ForkPullRequestRules.mergedStage(mergedAt: mergedAt, runs: runs.workflowRuns,
                                                         jobs: active.flatMap { jobs[$0.id] } ?? [],
                                                         releases: releases, now: now)
            var changedAt = mergedAt
            if case .published(let build) = stage {
                changedAt = releases.first { $0.tagName == build }?.publishedAt ?? mergedAt
            }
            items.append(ForkPullRequestItem(number: pull.number, title: pull.title, author: pull.user?.login ?? "",
                                             url: pull.htmlUrl,
                                             stage: ForkPullRequestRules.settled(stage, current: current),
                                             changedAt: changedAt))
        }
        return items
    }

    private func checks(of pull: ForkPullRequestAPI.Pull) async throws -> [ForkPullRequestAPI.Check] {
        let answer: ForkPullRequestAPI.Checks = try await get("commits/\(pull.head.sha)/check-runs?per_page=100")
        return answer.checkRuns
    }

    // MARK: Calls

    private func get<Answer: Decodable>(_ path: String) async throws -> Answer {
        let repository = ForkUpdateSupport.repository(info: Bundle.main.infoDictionary)
            ?? ForkPullRequestRules.defaultRepository
        return try await get(absolute: "repos/\(repository)/\(path)")
    }

    private func get<Answer: Decodable>(absolute path: String) async throws -> Answer {
        guard let url = URL(string: "https://api.github.com/\(path)") else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await Self.session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw Failure.status(status) }
        return try ForkPullRequestAPI.decoder().decode(Answer.self, from: data)
    }

    /// The token `gh` keeps for github.com, or nil: not installed, signed
    /// out, or no answer within five seconds. Never on the main thread.
    private static func readToken() -> String? {
        let paths = ["/opt/homebrew/bin/gh", "/usr/local/bin/gh", NSHomeDirectory() + "/.local/bin/gh"]
        guard let path = paths.first(where: FileManager.default.isExecutableFile) else { return nil }
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = ["auth", "token", "--hostname", "github.com"]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let giveUp = DispatchWorkItem { if process.isRunning { process.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 5, execute: giveUp)
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        giveUp.cancel()
        guard process.terminationStatus == 0 else { return nil }
        let token = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        return token.isEmpty ? nil : token
    }
}
