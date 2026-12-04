// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import Combine

/// Records what the trackpad gestures see for a short while, then copies a
/// plain report to the clipboard for whoever helps. Nothing runs, and the
/// gesture service only pays a lock check per event, until someone asks.
///
/// The counters are fed from the pointer input thread, under a lock; the
/// gestures' starts and actions from the main thread.
final class ForkTrackpadRecorder: ObservableObject {
    static let shared = ForkTrackpadRecorder()
    static let duration = 30

    enum State: Equatable {
        case idle
        case recording(secondsLeft: Int)
        case copied
    }

    @Published private(set) var state: State = .idle
    private(set) var lastReport: String?

    private let lock = NSLock()
    private var recording: ForkTrackpadRecording?
    private var context: ForkTrackpadRecording.Context?
    private var startedAt = Date()
    private var timer: Timer?

    private init() {}

    // MARK: - Main thread

    func start() {
        if case .recording = state { return }
        context = Self.currentContext()
        startedAt = Date()
        lock.withLock { recording = ForkTrackpadRecording() }
        state = .recording(secondsLeft: Self.duration)
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    /// Ends now, with what was seen so far.
    func finish() {
        guard case .recording = state else { return }
        timer?.invalidate()
        timer = nil
        let seen = lock.withLock { () -> ForkTrackpadRecording? in
            defer { recording = nil }
            return recording
        }
        guard let seen, let context else {
            state = .idle
            return
        }
        let seconds = max(1, Int(Date().timeIntervalSince(startedAt).rounded()))
        let report = seen.report(context, seconds: seconds)
        lastReport = report
        copyReport()
        state = .copied
    }

    func copyReport() {
        guard let lastReport else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lastReport, forType: .string)
    }

    private func tick() {
        guard case .recording(let left) = state else { return }
        if left <= 1 {
            finish()
        } else {
            state = .recording(secondsLeft: left - 1)
        }
    }

    func noteStart(_ start: ForkTrackpadRecordedStart, bundleID: String?, roles: [String]) {
        lock.withLock { recording?.noteStart(start, bundleID: bundleID, roles: roles) }
    }

    func noteCommit(_ action: String) {
        lock.withLock { recording?.commits[action, default: 0] += 1 }
    }

    var isRecording: Bool { lock.withLock { recording != nil } }

    // MARK: - Pointer input thread

    func noteEvent(type: CGEventType, event: CGEvent) {
        lock.withLock {
            guard recording != nil else { return }
            switch type {
            case .tapDisabledByTimeout:
                recording?.tapDisabledByTimeout += 1
            case .tapDisabledByUserInput:
                recording?.tapDisabledByUserInput += 1
            case .scrollWheel:
                recording?.scrollEvents += 1
                // Fields 99 and 123 are the scroll and momentum phases, the
                // ones `NSEvent.phase` reads, without building an NSEvent here.
                if event.getIntegerValueField(CGEventField(rawValue: 99)!) != 0 {
                    recording?.phasedScrollEvents += 1
                }
                if event.getIntegerValueField(CGEventField(rawValue: 123)!) != 0 {
                    recording?.momentumScrollEvents += 1
                }
            default:
                guard type.rawValue == ForkTrackpadEventDecoding.gestureEventType else { return }
                let field = unsafeBitCast(ForkTrackpadEventDecoding.gestureSubtypeField, to: CGEventField.self)
                recording?.gestureSubtypes[event.getIntegerValueField(field), default: 0] += 1
            }
        }
    }

    // MARK: - Context

    private static func currentContext() -> ForkTrackpadRecording.Context {
        let info = Bundle.main.infoDictionary
        let version = "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
        let frontmost = NSWorkspace.shared.frontmostApplication
        let checks = ForkTrackpadDiagnosticCheck.allCases.map { check in
            (name: check.preferenceKey, enabled: check.isEnabled(reading: readPreference))
        }
        let service = ForkTrackpadGestureService.shared
        return ForkTrackpadRecording.Context(
            appVersion: version,
            macOS: ProcessInfo.processInfo.operatingSystemVersionString,
            model: hardwareModel(),
            accessibilityTrusted: AXIsProcessTrusted(),
            featureWanted: ForkGestures.isWanted,
            serviceRunning: service.isRunning,
            tapEnabled: service.isTapEnabled,
            sessionActive: SessionActivity.shared.isActive,
            frontmostIgnored: WindowLayoutIgnoredApps.shared.contains(
                bundleID: frontmost?.bundleIdentifier, executablePath: frontmost?.executableURL?.path),
            systemChecks: checks,
            titlebarBand: ForkTrackpadTuning.titlebarBand.current)
    }

    private static func readPreference(_ key: String, _ domain: String) -> Bool? {
        guard let value = CFPreferencesCopyAppValue(key as CFString, domain as CFString) else { return nil }
        if let number = value as? NSNumber { return number.boolValue }
        return nil
    }

    private static func hardwareModel() -> String {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else { return "unknown Mac" }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else { return "unknown Mac" }
        return String(cString: buffer)
    }
}
