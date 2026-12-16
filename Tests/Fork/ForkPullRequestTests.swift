// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

enum ForkPullRequestTests {
    private typealias API = ForkPullRequestAPI
    private typealias Rules = ForkPullRequestRules

    private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    static func run(_ suite: TestSuite) {
        decoding(suite)
        open(suite)
        merged(suite)
        card(suite)
        strings(suite)
    }

    private static func check(_ id: Int, _ name: String, _ status: String, _ conclusion: String? = nil,
                              start: TimeInterval? = nil, end: TimeInterval? = nil) -> API.Check {
        API.Check(id: id, name: name, status: status, conclusion: conclusion,
                  startedAt: start.map { now + $0 }, completedAt: end.map { now + $0 })
    }

    private static func pull(_ number: Int = 72, login: String = "me", draft: Bool = false,
                             state: String? = "clean") -> API.Pull {
        API.Pull(number: number, title: "feat(x): y", htmlUrl: URL(string: "https://github.com/a/b/pull/\(number)")!,
                 user: API.User(login: login), head: API.Head(sha: "abc"), draft: draft, updatedAt: now,
                 mergedAt: nil, mergeableState: state)
    }

    private static func stage(_ checks: [API.Check], pull: API.Pull? = nil, noMachine: Set<Int> = [],
                              durations: [String: TimeInterval] = [:]) -> ForkPullRequestItem.Stage {
        Rules.openStage(pull: pull ?? self.pull(), checks: checks, noMachine: noMachine, durations: durations, now: now)
    }

    private static func item(_ number: Int, _ stage: ForkPullRequestItem.Stage, age: TimeInterval = 0) -> ForkPullRequestItem {
        ForkPullRequestItem(number: number, title: "t", author: "me", url: URL(string: "https://github.com")!,
                            stage: stage, changedAt: now - age)
    }

    private static func decoding(_ suite: TestSuite) {
        let json = """
        {"check_runs":[{"id":7,"name":"Build","status":"completed","conclusion":"success",
        "started_at":"2026-12-15T10:59:14Z","completed_at":"2026-12-15T11:27:19Z","output":{"annotations_count":0}},
        {"id":8,"name":"Swift","status":"queued","conclusion":null,"started_at":"2026-12-15T16:19:44Z",
        "completed_at":null,"output":{"annotations_count":0}}]}
        """
        let checks = try? API.decoder().decode(API.Checks.self, from: Data(json.utf8)).checkRuns
        suite.expect(checks?.count == 2 && checks?.first?.startedAt != nil && checks?.last?.completedAt == nil,
                     "GitHub's checks are read, dates and empty fields included")
        suite.expect(checks.map(Rules.durations) == ["Build": 1685], "a check's duration comes from one that passed")
        let pulls = try? API.decoder().decode([API.Pull].self, from: Data("""
        [{"number":72,"title":"t","html_url":"https://github.com/a/b/pull/72","user":{"login":"me"},
        "head":{"sha":"abc"},"draft":false,"updated_at":"2026-12-15T10:33:37Z","merged_at":null}]
        """.utf8))
        suite.expect(pulls?.first?.htmlUrl.absoluteString == "https://github.com/a/b/pull/72" && pulls?.first?.mergedAt == nil,
                     "GitHub's pull requests are read")
    }

    private static func open(_ suite: TestSuite) {
        let passed = check(1, "Seams", "completed", "success", start: -100, end: -90)
        suite.expect(stage([]) == .waiting(since: nil), "no check yet: waiting")
        let old = API.Pull(number: 57, title: "t", htmlUrl: URL(string: "https://github.com")!, user: nil,
                           head: API.Head(sha: "a"), updatedAt: now - 7200)
        suite.expect(stage([], pull: old) == .noChecks, "no check long after: nothing is on its way")
        suite.expect(stage([passed, check(2, "Build", "queued", start: -600)]) == .waiting(since: now - 600),
                     "a queued check waits since it was queued, without an estimate")
        suite.expect(stage([passed, check(2, "Build", "in_progress", start: -300)], durations: ["Build": 1200])
                        == .testing(done: 1, total: 2, eta: now + 900), "a running check ends when it usually does")
        suite.expect(stage([check(2, "Build", "in_progress", start: -300), check(3, "Swift", "queued", start: -300)],
                           durations: ["Build": 1200]) == .testing(done: 0, total: 2, eta: nil),
                     "no estimate while a check still waits for a machine")
        suite.expect(stage([passed, check(2, "Build", "completed", "failure")]) == .failed(check: "Build"),
                     "a failed check is named")
        suite.expect(stage([passed, check(2, "Build", "completed", "failure")], noMachine: [2]) == .noMachine,
                     "a check that never got a machine is not a failed test")
        suite.expect(stage([check(2, "Build", "completed", "failure"), check(3, "Swift", "completed", "failure")],
                           noMachine: [2]) == .failed(check: "Swift"), "a real failure comes before a missing machine")
        suite.expect(stage([check(1, "Note", "completed", "cancelled"), check(2, "Note", "completed", "success")]) == .ready,
                     "only the newest run of a check counts")
        suite.expect(stage([check(1, "Build", "completed", "failure"), check(9, "Build", "queued")]) == .waiting(since: nil),
                     "a check run again is no longer failed")
        suite.expect(stage([passed, check(2, "Claude", "completed", "skipped")]) == .ready, "a skipped check is no failure")
        suite.expect(stage([passed], pull: pull(state: "dirty")) == .conflict, "green checks do not hide a conflict")
        suite.expect(stage([passed], pull: pull(draft: true)) == .draft, "a draft is not ready to merge")
        suite.expect(Rules.isNoMachine(["The job was not acquired by Runner of type hosted even after multiple attempts"])
                        && !Rules.isNoMachine(["Process completed with exit code 1."]),
                     "GitHub's own words for a missing machine")
        suite.expect(Rules.follows(pull(login: "Me"), scope: .mine, login: "me")
                        && !Rules.follows(pull(login: "other"), scope: .mine, login: "me")
                        && Rules.follows(pull(login: "other"), scope: .team, login: "me")
                        && Rules.follows(pull(login: "other"), scope: .mine, login: nil),
                     "mine follows the account, and everyone's without one")
    }

    private static func merged(_ suite: TestSuite) {
        let merge = now - 3600
        func run(_ start: TimeInterval, _ end: TimeInterval, _ status: String, _ conclusion: String? = nil) -> API.Run {
            API.Run(id: Int(start), status: status, conclusion: conclusion, createdAt: merge + start, updatedAt: merge + end)
        }
        func stage(_ runs: [API.Run], jobs: [API.Job] = [], releases: [API.Release] = [], at date: Date = now)
            -> ForkPullRequestItem.Stage {
            Rules.mergedStage(mergedAt: merge, runs: runs, jobs: jobs, releases: releases, now: date)
        }
        let release = API.Release(tagName: "build-9", publishedAt: merge + 700)
        suite.expect(stage([], at: merge + 10) == .publishQueued(since: merge), "just merged: the release is on its way")
        suite.expect(stage([]) == .merged, "merged without a release: in the next update")
        suite.expect(stage([run(3, 5, "queued")], jobs: [API.Job(status: "completed")]) == .publishQueued(since: merge + 3),
                     "the release waits for a machine")
        suite.expect(stage([run(3, 5, "in_progress")], jobs: [API.Job(status: "completed"),
                                                             API.Job(status: "in_progress", startedAt: now - 60)])
                        == .publishing(eta: now - 60 + Rules.publishDuration), "the release is being built")
        suite.expect(stage([run(3, 710, "completed", "success")], releases: [release]) == .published(build: "build-9"),
                     "published once its build is out")
        suite.expect(stage([run(-900, 710, "completed", "success")], releases: [release]) == .merged,
                     "a release started before the merge does not hold it")
        suite.expect(stage([run(3, 9, "completed", "cancelled"), run(60, 710, "completed", "success")], releases: [release])
                        == .published(build: "build-9"), "a later release holds an earlier merge")
        suite.expect(stage([run(3, 710, "completed", "success")],
                           releases: [API.Release(tagName: "build-9", prerelease: true, publishedAt: merge + 700)]) == .merged,
                     "a withdrawn build is not an update")
        suite.expect(stage([], releases: [release], at: merge + 40 * 3600) == .published(build: "build-9")
                        && stage([run(3, 9, "completed", "failure")], releases: [release], at: merge + 40 * 3600)
                        == .published(build: "build-9"), "an old merge is out with the first release after it")
        suite.expect(Rules.settled(.published(build: "build-9"), current: 8) == .published(build: "build-9")
                        && Rules.settled(.published(build: "build-9"), current: 9) == .installed
                        && Rules.settled(.published(build: "build-9"), current: nil) == .installed
                        && Rules.settled(.merged, current: 9) == .merged, "a build already running here is no update")
        suite.expect(stage([run(3, 9, "completed", "failure")]) == .publishFailed, "a failed release is said")
    }

    private static func card(_ suite: TestSuite) {
        let sorted = Rules.sorted([item(1, .failed(check: "x"), age: 9 * 86400), item(2, .ready),
                                   item(3, .testing(done: 1, total: 2, eta: nil)), item(4, .conflict)], now: now)
        suite.expect(sorted.map(\.number) == [4, 3, 2, 1], "what needs a hand first, what was left alone last")
        suite.expect(Rules.interval(authenticated: false, items: [item(1, .waiting(since: nil))], failing: false) == 600
                        && Rules.interval(authenticated: true, items: [item(1, .waiting(since: nil))], failing: false) == 30
                        && Rules.interval(authenticated: true, items: [item(1, .ready)], failing: false) == 120,
                     "anonymous calls stay under GitHub's limit")
        suite.expect(Rules.footerRows(count: 5, room: 900) == 3 && Rules.footerRows(count: 2, room: 900) == 2
                        && Rules.footerRows(count: 0, room: 900) == 1 && Rules.footerRows(count: 5, room: 180) == 1,
                     "the strip gives up rows before the page above is too short")
        suite.expect((0...5).allSatisfy { count in
            stride(from: 170.0, through: 900, by: 10).allSatisfy {
                $0 - Rules.footerHeight(count: count, room: $0) >= Rules.pageMinimum || Rules.footerRows(count: count, room: $0) == 1
            }
        }, "whatever the height, more than one row always leaves the page its minimum")
        suite.expect(Rules.recent([item(1, .ready, age: 500), item(2, .installed, age: 10), item(3, .failed(check: "x"), age: 900),
                                   item(4, .draft, age: 90)]).map(\.number) == [2, 4, 1], "the strip shows the last three to move")
        progress(suite)
        suite.expect(Rules.shortTitle("feat(curtain): add a tour") == "add a tour" && Rules.shortTitle("fix: y") == "y"
                        && Rules.shortTitle("Add a tour: part 2") == "Add a tour: part 2" && Rules.shortTitle("feat: ") == "feat: ",
                     "a title loses its type only")
        let fr = Locale(identifier: "fr")
        suite.expect(Rules.duration(20, locale: fr).contains("1") && Rules.duration(5 * 3600 + 900, locale: fr).contains("5")
                        && Rules.remaining(now - 1, now: now, locale: fr) == nil, "an estimate gone by is not shown")
    }

    private static func progress(_ suite: TestSuite) {
        let checks = Rules.progress([check(1, "Seams", "completed", "success"), check(2, "Build", "in_progress", start: -300),
                                     check(3, "Swift", "queued", start: -600)])
        suite.expect(checks == .init(done: 1, total: 3, left: ["Build", "Swift"], runningSince: now - 300),
                     "the checks left are named, the running one timed")
        var running = item(1, .testing(done: 1, total: 2, eta: now + 900))
        suite.expect(Rules.fraction(running, now: now) == 0.5, "without a start, the bar counts the checks")
        running.checks = .init(done: 1, total: 2, left: ["Build"], runningSince: now - 300)
        suite.expect(Rules.fraction(running, now: now) == 0.25, "the bar follows the time when the end is known")
        suite.expect(Rules.fraction(running, now: now + 9000) == 0.97 && Rules.fraction(item(1, .ready), now: now) == nil,
                     "a late check never fills its bar, and nothing under way has none")
    }

    private static func strings(_ suite: TestSuite) {
        let defaults = UserDefaults(suiteName: "fork-pull-requests-tests")!
        defaults.removePersistentDomain(forName: "fork-pull-requests-tests")
        suite.expect(ForkPullRequestDisplay.current(in: defaults) == nil, "off, neither the page nor the strip")
        defaults.set(true, forKey: ForkDefaultsKey.pullRequestsEnabled)
        suite.expect(ForkPullRequestDisplay.current(in: defaults) == .page, "a page of its own by default")
        defaults.set("footer", forKey: ForkDefaultsKey.pullRequestsDisplay)
        suite.expect(ForkPullRequestDisplay.current(in: defaults) == .footer, "or the strip, never both")
        defaults.removePersistentDomain(forName: "fork-pull-requests-tests")
        let all = AppLanguage.allCases.map(ForkPullRequestStrings.strings)
        suite.expect(all.allSatisfy { strings in
            Mirror(reflecting: strings).children.allSatisfy {
                guard let value = $0.value as? String else { return false }
                return !value.isEmpty && !value.contains("\u{2014}")
            }
        }, "every pull request text exists in every language, without an em dash")
        suite.expect(all.allSatisfy { text in
            [text.offline, text.tests, text.remaining, text.failed, text.testsLeft].allSatisfy { $0.components(separatedBy: "%@").count == 2 }
        }, "the texts that take a value take one in every language")
        suite.expect(AppLanguage.allCases.allSatisfy { language in
            let status = ForkPullRequestStrings.strings(language).status(.testing(done: 3, total: 4, eta: now + 900), now: now,
                                                                         locale: language.formattingLocale())
            return status.contains("3/4") && status.contains("15")
        }, "the tests done and the time left read in every language")
        suite.expect(ForkPullRequestDefaults.registered.keys.allSatisfy {
            $0.hasPrefix("fork.pullRequests.") && ForkDefaults.backupKeys.contains($0)
        } && ForkPullRequestDefaults.registered[ForkDefaultsKey.pullRequestsEnabled] as? Bool == false,
                     "the feature starts off and its settings go into the backup")
    }
}
