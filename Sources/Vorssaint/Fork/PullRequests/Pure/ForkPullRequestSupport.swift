// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

extension ForkDefaultsKey {
    static let pullRequestsEnabled = "fork.pullRequests.enabled"
    /// `ForkPullRequestScope`: the person's own pull requests, or everyone's.
    static let pullRequestsScope = "fork.pullRequests.scope"
}

enum ForkPullRequestDefaults {
    static let registered: [String: Any] = [
        ForkDefaultsKey.pullRequestsEnabled: false,
        ForkDefaultsKey.pullRequestsScope: ForkPullRequestScope.fallback.rawValue,
    ]
}

enum ForkPullRequestScope: String, CaseIterable {
    case mine, team

    static let fallback = ForkPullRequestScope.mine

    init(stored: String?) {
        self = stored.flatMap(ForkPullRequestScope.init(rawValue:)) ?? .fallback
    }
}

/// What GitHub's REST API answers, cut to what is read here (decoded with
/// `convertFromSnakeCase` and ISO 8601 dates).
enum ForkPullRequestAPI {
    struct User: Decodable, Equatable { let login: String }
    struct Head: Decodable, Equatable { let sha: String }

    struct Pull: Decodable, Equatable {
        let number: Int
        let title: String
        let htmlUrl: URL
        let user: User?
        let head: Head
        var draft: Bool?
        let updatedAt: Date
        var mergedAt: Date?
        /// Only answered for a single pull request, never in a list.
        var mergeableState: String?
    }

    struct Checks: Decodable, Equatable { let checkRuns: [Check] }

    struct Check: Decodable, Equatable {
        struct Output: Decodable, Equatable { var annotationsCount: Int? }
        let id: Int
        let name: String
        let status: String
        var conclusion: String?
        var startedAt: Date?
        var completedAt: Date?
        var output: Output?

        var isRunning: Bool { status == "in_progress" }
        var isCompleted: Bool { status == "completed" }
        var failed: Bool {
            isCompleted && !["success", "neutral", "skipped"].contains(conclusion ?? "")
        }
    }

    struct Annotation: Decodable, Equatable { var message: String? }

    struct Runs: Decodable, Equatable { let workflowRuns: [Run] }

    struct Run: Decodable, Equatable {
        let id: Int
        let status: String
        var conclusion: String?
        let createdAt: Date
        let updatedAt: Date
    }

    struct Jobs: Decodable, Equatable { let jobs: [Job] }

    struct Job: Decodable, Equatable {
        let status: String
        var startedAt: Date?
    }

    struct Release: Decodable, Equatable {
        let tagName: String
        var draft: Bool?
        var prerelease: Bool?
        var publishedAt: Date?
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

/// One pull request as the island tells it.
struct ForkPullRequestItem: Equatable, Identifiable {
    enum Stage: Equatable {
        /// GitHub has no machine for it yet: for how long, never until when.
        case waiting(since: Date?)
        /// Nothing ever ran for it, long after it last moved.
        case noChecks
        /// `eta` only when every check left is running.
        case testing(done: Int, total: Int, eta: Date?)
        case failed(check: String)
        /// GitHub gave up looking for a machine: run it again, the code is
        /// not at fault.
        case noMachine
        case conflict
        case draft
        case ready
        case publishQueued(since: Date)
        case publishing(eta: Date)
        case publishFailed
        /// Merged without a build of its own: it ships with the next one.
        case merged
        case published(build: String)
    }

    let number: Int
    let title: String
    let author: String
    let url: URL
    let stage: Stage
    /// When it last moved: one left alone for days goes last.
    let changedAt: Date

    var id: Int { number }
}

enum ForkPullRequestRules {
    /// A local build has no feed of its own (`ForkUpdateSupport.repository`).
    static let defaultRepository = "hectorpasserat2004-create/swishsaint"
    static let releaseWorkflow = "fork-release.yml"
    static let fallbackTestDuration: TimeInterval = 28 * 60
    static let publishDuration: TimeInterval = 13 * 60
    /// How far back a merged pull request is followed.
    static let mergedWindow: TimeInterval = 24 * 3600

    // MARK: Reading GitHub

    /// A check run again leaves its earlier results in the list: only the
    /// newest of each name counts.
    static func latest(_ checks: [ForkPullRequestAPI.Check]) -> [ForkPullRequestAPI.Check] {
        Dictionary(grouping: checks, by: \.name)
            .compactMap { $0.value.max { $0.id < $1.id } }
            .sorted { $0.id < $1.id }
    }

    static func isNoMachine(_ messages: [String]) -> Bool {
        messages.contains { $0.localizedCaseInsensitiveContains("not acquired by runner") }
    }

    /// How long each check took, from a pull request whose checks passed.
    static func durations(_ checks: [ForkPullRequestAPI.Check]) -> [String: TimeInterval] {
        var durations: [String: TimeInterval] = [:]
        for check in latest(checks) where check.conclusion == "success" {
            guard let start = check.startedAt, let end = check.completedAt, end > start else { continue }
            durations[check.name] = end.timeIntervalSince(start)
        }
        return durations
    }

    /// `noMachine`: the ids of the failed checks GitHub never found a
    /// machine for.
    static func openStage(pull: ForkPullRequestAPI.Pull, checks: [ForkPullRequestAPI.Check], noMachine: Set<Int>,
                          durations: [String: TimeInterval], now: Date) -> ForkPullRequestItem.Stage {
        let checks = latest(checks)
        let failures = checks.filter(\.failed)
        // A test that really failed matters more than one that never ran.
        if let failure = failures.first(where: { !noMachine.contains($0.id) }) { return .failed(check: failure.name) }
        if !failures.isEmpty { return .noMachine }
        let left = checks.filter { !$0.isCompleted }
        if checks.isEmpty { return now.timeIntervalSince(pull.updatedAt) < 3600 ? .waiting(since: nil) : .noChecks }
        if !left.isEmpty {
            let running = left.filter(\.isRunning)
            guard !running.isEmpty else { return .waiting(since: left.compactMap(\.startedAt).min()) }
            var eta: Date?
            if running.count == left.count {
                eta = running.map { ($0.startedAt ?? now) + (durations[$0.name] ?? fallbackTestDuration) }.max()
            }
            return .testing(done: checks.count - left.count, total: checks.count, eta: eta)
        }
        if pull.mergeableState == "dirty" { return .conflict }
        return pull.draft == true ? .draft : .ready
    }

    /// A run started by this merge or by a later one holds it: `main` only
    /// grows. The releases run one at a time, so the build published while
    /// such a run was alive is the one that carries it.
    static func mergedStage(mergedAt: Date, runs: [ForkPullRequestAPI.Run], jobs: [ForkPullRequestAPI.Job],
                            releases: [ForkPullRequestAPI.Release], now: Date) -> ForkPullRequestItem.Stage {
        let runs = covering(mergedAt: mergedAt, runs: runs)
        for run in runs where run.conclusion == "success" {
            let shipped = releases.first {
                guard $0.draft != true, $0.prerelease != true, let date = $0.publishedAt else { return false }
                return date >= run.createdAt && date <= run.updatedAt + 60
            }
            if let shipped { return .published(build: shipped.tagName) }
        }
        if let active = activeRun(runs) {
            // The first job only decides whether to publish; the second one does it.
            if jobs.count > 1, let job = jobs.last, job.status == "in_progress" {
                return .publishing(eta: (job.startedAt ?? now) + publishDuration)
            }
            return .publishQueued(since: active.createdAt)
        }
        if runs.isEmpty, now.timeIntervalSince(mergedAt) < 120 { return .publishQueued(since: mergedAt) }
        if let last = runs.last, ["failure", "timed_out", "startup_failure"].contains(last.conclusion ?? "") {
            return .publishFailed
        }
        return .merged
    }

    /// The release runs that hold a merge, oldest first.
    static func covering(mergedAt: Date, runs: [ForkPullRequestAPI.Run]) -> [ForkPullRequestAPI.Run] {
        runs.filter { $0.createdAt >= mergedAt - 5 }.sorted { $0.createdAt < $1.createdAt }
    }

    static func activeRun(_ runs: [ForkPullRequestAPI.Run]) -> ForkPullRequestAPI.Run? {
        runs.filter { $0.status != "completed" }.min { $0.createdAt < $1.createdAt }
    }

    static func changedAt(pull: ForkPullRequestAPI.Pull, checks: [ForkPullRequestAPI.Check]) -> Date {
        checks.flatMap { [$0.startedAt, $0.completedAt] }.compactMap { $0 }.max() ?? pull.updatedAt
    }

    /// Whose pull requests to follow. Without an account nobody is « me »:
    /// everyone's.
    static func follows(_ pull: ForkPullRequestAPI.Pull, scope: ForkPullRequestScope, login: String?) -> Bool {
        guard scope == .mine, let login else { return true }
        return pull.user?.login.caseInsensitiveCompare(login) == .orderedSame
    }

    /// Anonymous calls are limited to 60 an hour, shared with the updater.
    static func interval(authenticated: Bool, items: [ForkPullRequestItem], failing: Bool) -> TimeInterval {
        guard authenticated else { return 10 * 60 }
        if failing { return 2 * 60 }
        return items.contains { isMoving($0.stage) } ? 30 : 2 * 60
    }

    static func isMoving(_ stage: ForkPullRequestItem.Stage) -> Bool {
        switch stage {
        case .waiting, .testing, .publishQueued, .publishing: return true
        default: return false
        }
    }

    // MARK: The card

    /// What moves or needs a hand first; one left alone for days goes last.
    static func sorted(_ items: [ForkPullRequestItem], now: Date) -> [ForkPullRequestItem] {
        func key(_ item: ForkPullRequestItem) -> (Int, Int, Int) {
            (now.timeIntervalSince(item.changedAt) > 3 * 24 * 3600 ? 1 : 0, rank(item.stage), -item.number)
        }
        return items.sorted { key($0) < key($1) }
    }

    private static func rank(_ stage: ForkPullRequestItem.Stage) -> Int {
        switch stage {
        case .failed, .noMachine, .publishFailed, .conflict: return 0
        case .publishing, .publishQueued: return 1
        case .testing, .waiting: return 2
        case .ready: return 3
        case .published, .merged: return 4
        case .draft, .noChecks: return 5
        }
    }

    /// « feat(curtain): add a tour » reads « add a tour » beside its number.
    static func shortTitle(_ title: String) -> String {
        guard let range = title.range(of: #"^[a-z]+(\([^)]*\))?!?:\s*"#, options: .regularExpression),
              range.upperBound < title.endIndex else { return title }
        return String(title[range.upperBound...])
    }

    static let headerHeight: Double = 20
    static let rowHeight: Double = 22
    static let cardPadding: Double = 10
    static let maximumRows = 3
    /// What the usage cards above always keep: one row of them.
    static let usageMinimum: Double = 96

    /// An empty or first reading takes one row, for its sentence.
    static func cardHeight(rows: Int) -> Double {
        cardPadding * 2 + headerHeight + rowHeight * Double(max(1, min(maximumRows, rows)))
    }

    /// The rows a page of this height has room for, under the usage cards.
    static func rows(count: Int, pageHeight: Double, spacing: Double) -> Int {
        let room = pageHeight - usageMinimum - spacing - cardPadding * 2 - headerHeight
        return max(1, min(maximumRows, count, Int((room / rowHeight).rounded(.down))))
    }

    static func symbol(_ stage: ForkPullRequestItem.Stage) -> String {
        switch stage {
        case .waiting, .publishQueued: return "hourglass"
        case .testing: return "arrow.triangle.pull"
        case .failed, .publishFailed: return "xmark.circle.fill"
        case .noMachine: return "arrow.clockwise.circle.fill"
        case .conflict: return "exclamationmark.triangle.fill"
        case .draft: return "pencil.circle"
        case .noChecks: return "circle.dashed"
        case .ready: return "checkmark.circle.fill"
        case .publishing: return "shippingbox"
        case .merged: return "arrow.triangle.merge"
        case .published: return "arrow.down.circle.fill"
        }
    }

    /// « ~15min »; nil once the estimate is past: no made-up figure.
    static func remaining(_ eta: Date?, now: Date, locale: Locale) -> String? {
        guard let eta, eta > now else { return nil }
        return "~" + duration(eta.timeIntervalSince(now), locale: locale)
    }

    static func duration(_ seconds: TimeInterval, locale: Locale) -> String {
        let minutes = max(1, Int((seconds / 60).rounded()))
        // Past an hour the minutes are noise.
        let shown = minutes < 60 ? Duration.seconds(minutes * 60) : Duration.seconds((minutes / 60) * 3600)
        return shown.formatted(.units(allowed: [.hours, .minutes], width: .narrow, maximumUnitCount: 1).locale(locale))
    }
}
