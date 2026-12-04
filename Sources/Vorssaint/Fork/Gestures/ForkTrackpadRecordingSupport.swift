// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

/// Why a gesture that began somewhere other than the Dock found no title bar.
/// Each case is one of the guards on the way to `ForkTrackpadTitlebar`, so a
/// report says which one let the gesture go.
enum ForkTrackpadTitlebarMiss: Equatable {
    /// No on-screen window of another app under the pointer.
    case noWindowOwner
    /// The window's app is not an ordinary app (a menu bar item, an agent).
    case notRegularApp
    /// The app is in Window Layout's ignored list.
    case ignoredApp
    /// Accessibility answered nothing at that point, with its error code.
    case hitTestFailed(Int32)
    /// The element's ancestors never reached a window.
    case noWindowInPath
    /// The window gave no frame.
    case noFrame
    /// A window was reached, and the title bar rules refused the point.
    case refused(ForkTrackpadTitlebar.Verdict)

    var label: String {
        switch self {
        case .noWindowOwner: return "no window of another app under the pointer"
        case .notRegularApp: return "the window's app is not a regular app"
        case .ignoredApp: return "the app is in Window Layout's ignored list"
        case .hitTestFailed(let code): return "Accessibility hit test failed (AXError \(code))"
        case .noWindowInPath: return "no window among the element's ancestors"
        case .noFrame: return "the window gave no frame"
        case .refused(let verdict):
            switch verdict {
            case .titlebar: return "title bar"
            case .unsupportedWindow(let subrole): return "window kind not handled (subrole \(subrole ?? "none"))"
            case .excludedElement(let role): return "began on a control (\(role))"
            case .outsideBand: return "below the title bar band"
            }
        }
    }
}

/// What a gesture began on, as the service resolved it.
enum ForkTrackpadRecordedStart: Equatable {
    case dockApp, dockTrash, dockFinder, dockMinimizedWindow, titlebar
    case nothing(ForkTrackpadTitlebarMiss)

    var label: String {
        switch self {
        case .dockApp: return "Dock app icon"
        case .dockTrash: return "Dock Trash"
        case .dockFinder: return "Dock Finder icon"
        case .dockMinimizedWindow: return "Dock minimized window"
        case .titlebar: return "title bar"
        case .nothing(let miss): return "nothing, \(miss.label)"
        }
    }
}

/// What the gestures saw during a recording. Counts and kinds only: no key,
/// no text, no window title, no position. Apps are named by bundle id and
/// Accessibility elements by role, which is what tells a title bar apart.
struct ForkTrackpadRecording: Equatable {
    struct Start: Equatable {
        var start: ForkTrackpadRecordedStart
        var bundleID: String?
        /// Roles from the element under the pointer up to its window.
        var roles: [String]
    }

    /// How the app and the system stood when the recording began.
    struct Context: Equatable {
        var appVersion: String
        var macOS: String
        var model: String
        var accessibilityTrusted: Bool
        var featureWanted: Bool
        var serviceRunning: Bool
        var tapEnabled: Bool
        var sessionActive: Bool
        var frontmostIgnored: Bool
        /// The trackpad settings the gestures depend on, nil when unknown.
        var systemChecks: [(name: String, enabled: Bool?)]
        var titlebarBand: Double

        static func == (lhs: Context, rhs: Context) -> Bool {
            lhs.appVersion == rhs.appVersion && lhs.macOS == rhs.macOS && lhs.model == rhs.model
                && lhs.accessibilityTrusted == rhs.accessibilityTrusted
                && lhs.featureWanted == rhs.featureWanted && lhs.serviceRunning == rhs.serviceRunning
                && lhs.tapEnabled == rhs.tapEnabled && lhs.sessionActive == rhs.sessionActive
                && lhs.frontmostIgnored == rhs.frontmostIgnored && lhs.titlebarBand == rhs.titlebarBand
                && lhs.systemChecks.map(\.name) == rhs.systemChecks.map(\.name)
                && lhs.systemChecks.map(\.enabled) == rhs.systemChecks.map(\.enabled)
        }
    }

    /// Only the first ones: thirty seconds of gestures say all there is.
    static let maxStarts = 40
    static let maxRoles = 8

    var scrollEvents = 0
    /// Scrolls with a phase: a trackpad's or a Magic Mouse's, not a wheel's.
    var phasedScrollEvents = 0
    var momentumScrollEvents = 0
    /// Gesture events by their subtype, recognized or not.
    var gestureSubtypes: [Int64: Int] = [:]
    var tapDisabledByTimeout = 0
    var tapDisabledByUserInput = 0
    var starts: [Start] = []
    var droppedStarts = 0
    /// Actions done, by name.
    var commits: [String: Int] = [:]

    mutating func noteStart(_ start: ForkTrackpadRecordedStart, bundleID: String?, roles: [String]) {
        guard starts.count < Self.maxStarts else {
            droppedStarts += 1
            return
        }
        starts.append(Start(start: start, bundleID: bundleID, roles: Array(roles.prefix(Self.maxRoles))))
    }

    /// The likely reason, first, for whoever reads the report.
    func findings(_ context: Context) -> [String] {
        var findings: [String] = []
        if !context.featureWanted {
            findings.append("Trackpad gestures are switched off in Extras.")
        }
        if !context.accessibilityTrusted {
            findings.append("Accessibility is not granted to this app (or macOS still holds a stale entry): nothing can work.")
        }
        if context.featureWanted && context.accessibilityTrusted && !context.serviceRunning {
            findings.append("The gesture listener is not running although the feature is on and Accessibility granted.")
        }
        if context.serviceRunning && !context.tapEnabled {
            findings.append("The gesture listener exists but macOS has it disabled.")
        }
        if context.frontmostIgnored {
            findings.append("The frontmost app is in Window Layout's ignored list, so gestures pause for it.")
        }
        if tapDisabledByTimeout + tapDisabledByUserInput > 0 {
            findings.append("macOS cut the listener \(tapDisabledByTimeout + tapDisabledByUserInput) time(s) during the recording.")
        }
        if context.serviceRunning && scrollEvents == 0 && gestureSubtypes.isEmpty {
            findings.append("The listener received no trackpad event at all.")
        } else if scrollEvents > 0 && phasedScrollEvents == 0 {
            findings.append("Scrolls arrived without any phase: they look like a mouse wheel, not a trackpad.")
        }
        let recognized: Set<Int64> = [ForkTrackpadEventDecoding.magnifySubtype,
                                      ForkTrackpadEventDecoding.smartMagnifySubtype]
        if !gestureSubtypes.isEmpty && gestureSubtypes.keys.allSatisfy({ !recognized.contains($0) }) {
            findings.append("Gesture events arrived but none with a known subtype: pinches are not recognized on this system.")
        }
        if !starts.isEmpty && !starts.contains(where: { if case .nothing = $0.start { return false } else { return true } }) {
            findings.append("Every gesture began on nothing the gestures handle (see the gestures below).")
        }
        if findings.isEmpty {
            findings.append(starts.isEmpty
                ? "No gesture began during the recording."
                : "Nothing wrong stands out.")
        }
        return findings
    }

    func report(_ context: Context, seconds: Int) -> String {
        var lines: [String] = ["Swishsaint trackpad gestures diagnostic"]
        lines.append("App \(context.appVersion) · macOS \(context.macOS) · \(context.model) · \(seconds) s")
        lines.append("")
        lines.append("Findings:")
        lines += findings(context).map { "- \($0)" }
        lines.append("")
        lines.append("State:")
        lines.append("- feature on: \(yes(context.featureWanted)), Accessibility: \(yes(context.accessibilityTrusted))")
        lines.append("- listener running: \(yes(context.serviceRunning)), enabled: \(yes(context.tapEnabled)), session active: \(yes(context.sessionActive))")
        lines.append("- frontmost app ignored: \(yes(context.frontmostIgnored)), title bar band: \(Int(context.titlebarBand)) pt")
        for check in context.systemChecks {
            lines.append("- \(check.name): \(check.enabled.map(yes) ?? "unknown")")
        }
        lines.append("")
        lines.append("Events:")
        lines.append("- scrolls: \(scrollEvents) (with a phase: \(phasedScrollEvents), momentum: \(momentumScrollEvents))")
        let subtypes = gestureSubtypes.keys.sorted().map { "\($0)×\(gestureSubtypes[$0] ?? 0)" }
        lines.append("- gesture events by subtype: \(subtypes.isEmpty ? "none" : subtypes.joined(separator: ", "))")
        lines.append("- listener cut by macOS: timeout \(tapDisabledByTimeout), user input \(tapDisabledByUserInput)")
        let done = commits.keys.sorted().map { "\($0)×\(commits[$0] ?? 0)" }
        lines.append("- actions done: \(done.isEmpty ? "none" : done.joined(separator: ", "))")
        lines.append("")
        lines.append("Gestures (\(starts.count + droppedStarts)):")
        if starts.isEmpty { lines.append("- none") }
        for (index, start) in starts.enumerated() {
            var line = "\(index + 1). \(start.start.label)"
            if let bundleID = start.bundleID { line += " · \(bundleID)" }
            if !start.roles.isEmpty { line += " · \(start.roles.joined(separator: " > "))" }
            lines.append(line)
        }
        if droppedStarts > 0 { lines.append("… and \(droppedStarts) more") }
        return lines.joined(separator: "\n")
    }

    private func yes(_ value: Bool) -> String { value ? "yes" : "no" }
}
