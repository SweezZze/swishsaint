// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

enum ForkTrackpadRecordingTests {
    static func run(_ suite: TestSuite) {
        findings(suite)
        report(suite)
        strings(suite)
    }

    private static func context(wanted: Bool = true, trusted: Bool = true, running: Bool = true,
                                enabled: Bool = true) -> ForkTrackpadRecording.Context {
        ForkTrackpadRecording.Context(appVersion: "1.0 (42)", macOS: "Version 27.2.1", model: "Mac17,2",
                                      accessibilityTrusted: trusted, featureWanted: wanted,
                                      serviceRunning: running, tapEnabled: enabled, sessionActive: true,
                                      frontmostIgnored: false,
                                      systemChecks: [(name: "TrackpadPinch", enabled: true)],
                                      titlebarBand: 40)
    }

    private static func findings(_ suite: TestSuite) {
        let empty = ForkTrackpadRecording()
        suite.expect(empty.findings(context(trusted: false, running: false)).first?.contains("Accessibility") == true,
                     "missing Accessibility comes first")
        suite.expect(empty.findings(context(wanted: false, running: false)).first?.contains("switched off") == true,
                     "gestures switched off are said")
        suite.expect(empty.findings(context()).contains { $0.contains("no trackpad event") },
                     "a running listener that heard nothing is said")

        var wheel = ForkTrackpadRecording()
        wheel.scrollEvents = 12
        suite.expect(wheel.findings(context()).contains { $0.contains("mouse wheel") },
                     "scrolls without a phase are told apart from a trackpad's")

        var unknown = ForkTrackpadRecording()
        unknown.scrollEvents = 5
        unknown.phasedScrollEvents = 5
        unknown.gestureSubtypes = [31: 4]
        suite.expect(unknown.findings(context()).contains { $0.contains("known subtype") },
                     "gesture events of an unknown subtype are flagged")
        unknown.gestureSubtypes[ForkTrackpadEventDecoding.magnifySubtype] = 3
        suite.expect(!unknown.findings(context()).contains { $0.contains("known subtype") },
                     "a known pinch among them is not flagged")

        var missed = ForkTrackpadRecording()
        missed.scrollEvents = 5
        missed.phasedScrollEvents = 5
        missed.noteStart(.nothing(.refused(.outsideBand)), bundleID: "com.apple.Safari", roles: ["AXGroup"])
        suite.expect(missed.findings(context()).contains { $0.contains("began on nothing") },
                     "gestures that all missed are flagged")
        missed.noteStart(.titlebar, bundleID: "com.apple.Safari", roles: ["AXWindow"])
        suite.expect(missed.findings(context()) == ["Nothing wrong stands out."],
                     "one title bar hit clears it")
    }

    private static func report(_ suite: TestSuite) {
        var seen = ForkTrackpadRecording()
        seen.scrollEvents = 3
        seen.phasedScrollEvents = 3
        seen.commits["maximize"] = 1
        seen.noteStart(.nothing(.hitTestFailed(-25204)), bundleID: "com.apple.finder",
                       roles: Array(repeating: "AXGroup", count: 20))
        let text = seen.report(context(), seconds: 30)
        suite.expect(text.contains("macOS Version 27.2.1") && text.contains("Mac17,2"),
                     "the report names the system and the Mac")
        suite.expect(text.contains("AXError -25204") && text.contains("com.apple.finder"),
                     "a missed gesture says why and over which app")
        suite.expect(text.contains("maximize×1"), "actions done are counted")
        suite.expect(seen.starts[0].roles.count == ForkTrackpadRecording.maxRoles,
                     "the roles walked are capped")
        for _ in 0..<(ForkTrackpadRecording.maxStarts + 5) {
            seen.noteStart(.titlebar, bundleID: nil, roles: [])
        }
        suite.expect(seen.starts.count == ForkTrackpadRecording.maxStarts && seen.droppedStarts == 6,
                     "gestures past the cap are counted, not kept")
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = ForkTrackpadRecordingStrings.strings(language)
            let all = [text.title, text.caption, text.start, text.recordingFormat, text.finishNow,
                       text.copied, text.copyAgain]
            suite.expect(all.allSatisfy { !$0.isEmpty && !$0.contains("—") }
                            && text.recording(12).contains("12"),
                         "\(language.rawValue): every diagnostic text is there, with the seconds")
        }
    }
}
