// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hector Passerat

import Foundation

// The fork's own runner (fork/test.sh), same contract as the official one:
// every suite by default, `--suite=<name>` to pick, `--list` to list.
@main
struct ForkTests {
    static func main() {
        let suite = TestSuite()
        let groups: [(String, () -> Void)] = [
            ("fork-defaults", { ForkDefaultsTests.run(suite) }),
            ("fork-audio-input", { ForkAudioInputTests.run(suite) }),
            ("fork-meetings-pass-flow", { ForkMeetingPassFlowTests.run(suite) }),
            ("window-trackpad", { ForkTrackpadGestureTests.run(suite) }),
            ("fork-trackpad-edges", { ForkTrackpadEdgeSliderTests.run(suite) }),
            ("fork-update", { ForkUpdateTests.run(suite) }),
            ("fork-update-notes", { ForkUpdateNotesTests.run(suite) }),
            ("fork-support-popup", { ForkSupportPopupTests.run(suite) }),
            ("fork-dictation", { ForkDictationTests.run(suite) }),
            ("fork-dictation-machine", { ForkDictationMachineTests.run(suite) }),
            ("fork-dictation-replacements", { ForkDictationReplacementsTests.run(suite) }),
            ("fork-transcribe", { ForkTranscribeTests.run(suite) }),
            ("fork-menu-curtain", { ForkMenuCurtainTests.run(suite) }),
            ("fork-pull-requests", { ForkPullRequestTests.run(suite) }),
            ("fork-dictation-shortcuts", { ForkDictationShortcutTests.run(suite) }),
            ("fork-dictation-parakeet-offer", { ForkDictationParakeetOfferTests.run(suite) }),
            ("fork-dictation-history", { ForkDictationHistoryTests.run(suite) }),
            ("fork-dictation-history-search", { ForkDictationHistorySearchTests.run(suite) }),
            ("fork-notch-dictations", { ForkNotchDictationsTests.run(suite) }),
            ("fork-parakeet", { ForkParakeetTests.run(suite) }),
            ("fork-cohere", { ForkCohereTests.run(suite) }),
            ("fork-parakeet-store", { ForkParakeetStoreTests.run(suite) }),
            ("fork-parakeet-long", { ForkParakeetLongTests.run(suite) }),
            ("fork-meetings-machine", { ForkMeetingMachineTests.run(suite) }),
            ("fork-meetings-quality", { ForkMeetingQualityTests.run(suite) }),
            ("fork-meetings-folder", { ForkMeetingFolderTests.run(suite) }),
            ("fork-meetings-sidecar", { ForkMeetingSidecarTests.run(suite) }),
            ("fork-meetings-recovery", { ForkMeetingRecoveryTests.run(suite) }),
            ("fork-meetings-strings", { ForkMeetingStringsTests.run(suite) }),
            ("fork-meetings-settings", { ForkMeetingSettingsTests.run(suite) }),
            ("fork-meetings-live", { ForkMeetingLiveTests.run(suite) }),
            ("fork-meetings-capture", { ForkMeetingCaptureTests.run(suite) }),
            ("fork-meetings-finalize", { ForkMeetingFinalizeTests.run(suite) }),
            ("fork-meetings-store", { ForkMeetingStoreTests.run(suite) }),
            ("fork-meetings-behavior", { ForkMeetingBehaviorTests.run(suite) }),
            ("fork-meetings-service", { ForkMeetingServiceTests.run(suite) }),
            ("fork-meetings-fixes-g1", { ForkMeetingFixesG1Tests.run(suite) }),
            ("fork-meetings-titles", { ForkMeetingTitleRulesTests.run(suite) }),
            ("fork-meetings-resolver", { ForkMeetingResolverTests.run(suite) }),
            ("fork-meetings-detection", { ForkMeetingDetectionTests.run(suite) }),
            ("fork-meetings-detection-effects", { ForkMeetingDetectionEffectsTests.run(suite) }),
            ("fork-meetings-offer", { ForkMeetingOfferTests.run(suite) }),
            ("fork-meetings-detection-behavior", { ForkMeetingDetectionBehaviorTests.run(suite) }),
            ("fork-meetings-fixes-h1", { ForkMeetingFixesH1Tests.run(suite) }),
            ("fork-meetings-offer-h2", { ForkMeetingOfferH2Tests.run(suite) }),
            ("fork-meetings-apps", { ForkMeetingAppsTests.run(suite) }),
            ("fork-meetings-fixes-j", { ForkMeetingFixesJTests.run(suite) }),
            ("fork-meetings-fixes-k", { ForkMeetingFixesKTests.run(suite) }),
            ("fork-meetings-library", { ForkMeetingLibraryTests.run(suite) }),
            ("fork-meetings-library-effects", { ForkMeetingLibraryEffectsTests.run(suite) }),
            ("fork-meetings-fixes-m", { ForkMeetingFixesMTests.run(suite) }),
            ("fork-meetings-fixes-l", { ForkMeetingFixesLTests.run(suite) }),
            ("fork-meetings-transcript", { ForkMeetingTranscriptTests.run(suite) }),
            ("fork-meetings-fixes-o", { ForkMeetingFixesOTests.run(suite) }),
            ("fork-meetings-export", { ForkMeetingExportTests.run(suite) }),
            ("fork-meetings-fixes-n", { ForkMeetingFixesNTests.run(suite) }),
            ("fork-meetings-island", { ForkMeetingIslandTests.run(suite) }),
            ("fork-meetings-audio-only", { ForkMeetingAudioOnlyTests.run(suite) }),
            ("fork-meetings-finish-b", { ForkMeetingFinishBTests.run(suite) }),
            ("fork-meetings-finish-e", { ForkMeetingFinishETests.run(suite) }),
            ("fork-meetings-finish", { ForkMeetingFinishTests.run(suite) }),
            ("fork-immich", { ForkImmichTests.run(suite) }),
            ("fork-meetings-castral", { ForkMeetingCastralTests.run(suite) }),
            ("fork-meetings-company-folders", { ForkMeetingCompanyFolderTests.run(suite) }),
            ("fork-meetings-secrets", { ForkMeetingSecretsTests.run(suite) }),
            ("fork-meetings-finish-d", { ForkMeetingFinishDTests.run(suite) }),
            ("fork-meetings-w2-f", { ForkMeetingW2FTests.run(suite) }),
            ("fork-meetings-island-page", { ForkMeetingIslandPageTests.run(suite) }),
            ("fork-calendar-appointments", { ForkCalendarAppointmentsTests.run(suite) }),
            ("fork-island-fullscreen-media", { ForkIslandFullscreenMediaTests.run(suite) }),
            ("fork-macbackup-core", { ForkMacBackupCoreTests.run(suite) }),
            ("fork-macbackup-engine", { ForkMacBackupEngineTests.run(suite) }),
            ("fork-macbackup-agent", { ForkMacBackupAgentTests.run(suite) }),
            ("fork-macbackup-island", { ForkMacBackupIslandTests.run(suite) }),
            ("fork-macbackup-settings", { ForkMacBackupSettingsTests.run(suite) }),
            ("fork-macbackup-window", { ForkMacBackupWindowTests.run(suite) }),
            ("fork-glance-contracts", { ForkGlanceContractsTests.run(suite) }),
            ("fork-glance-filter", { ForkGlanceFilterTests.run(suite) }),
            ("fork-glance-features", { ForkGlanceFeaturesTests.run(suite) }),
            ("fork-glance-regression", { ForkGlanceRegressionTests.run(suite) }),
            ("fork-glance-calibration", { ForkGlanceCalibrationTests.run(suite) }),
            ("fork-glance-learning", { ForkGlanceLearningTests.run(suite) }),
            ("fork-glance-classifier", { ForkGlanceClassifierTests.run(suite) }),
            ("fork-glance-zones", { ForkGlanceZonesTests.run(suite) }),
            ("fork-glance-profiles", { ForkGlanceProfilesTests.run(suite) }),
            ("fork-glance-machine", { ForkGlanceMachineTests.run(suite) }),
            ("fork-glance-governor", { ForkGlanceGovernorTests.run(suite) }),
            ("fork-glance-trace", { ForkGlanceTraceTests.run(suite) }),
            ("fork-glance-presentation", { ForkGlancePresentationTests.run(suite) }),
            ("fork-glance-targeting", { ForkGlanceTargetingTests.run(suite) }),
            ("fork-glance-strings", { ForkGlanceStringsTests.run(suite) }),
            ("fork-glance-service", { ForkGlanceServiceTests.run(suite) }),
            ("fork-glance-calibration-plan", { ForkGlanceCalibrationPlanTests.run(suite) }),
            ("fork-glance-settings", { ForkGlanceSettingsTests.run(suite) }),
            ("fork-glance-island", { ForkGlanceIslandTests.run(suite) }),
            ("fork-glance-journal", { ForkGlanceJournalTests.run(suite) }),
        ]
        var selected = Set<String>()
        var listOnly = false
        for argument in CommandLine.arguments.dropFirst() {
            if argument == "--list" {
                listOnly = true
                continue
            }
            guard argument.hasPrefix("--suite="),
                  groups.contains(where: { $0.0 == String(argument.dropFirst(8)) }) else {
                fputs("Unknown test selection: \(argument)\n", stderr)
                exit(2)
            }
            selected.insert(String(argument.dropFirst(8)))
        }
        if listOnly {
            groups.forEach { print($0.0) }
            exit(0)
        }
        for (name, body) in groups where selected.isEmpty || selected.contains(name) {
            suite.run(name, body)
        }
        suite.finish()
    }
}
