// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Hector Passerat

import SwiftUI

/// The fork's features, each with its own switch on the Extras page and a
/// page of its own in the Settings sidebar (`ForkSettingsPages`).
///
/// Never a case of the official `AppFeature`: that would touch a dozen
/// official files. A feature added here appears on the Extras page alone,
/// and in the sidebar with one more row in `SettingsDirectory`.
enum ForkFeature: String, CaseIterable, Identifiable {
    case trackpadGestures
    case dictation
    case meetings
    case macBackup
    case glanceFocus
    case fileTranscription
    case menuCurtain
    case pullRequests

    var id: String { rawValue }

    /// The setting that switches it on.
    var enabledKey: String {
        switch self {
        case .trackpadGestures: return ForkDefaultsKey.gesturesEnabled
        case .dictation: return ForkDefaultsKey.dictationEnabled
        case .meetings: return ForkDefaultsKey.meetingsEnabled
        case .macBackup: return ForkDefaultsKey.macBackupEnabled
        case .glanceFocus: return ForkDefaultsKey.glanceEnabled
        case .fileTranscription: return ForkDefaultsKey.transcribeEnabled
        case .menuCurtain: return ForkDefaultsKey.menuCurtainEnabled
        case .pullRequests: return ForkDefaultsKey.pullRequestsEnabled
        }
    }

    var symbol: String {
        switch self {
        case .trackpadGestures: return "hand.draw"
        case .dictation: return "waveform"
        case .meetings: return "record.circle"
        case .macBackup: return "clock.arrow.circlepath"
        case .glanceFocus: return "eyes"
        case .fileTranscription: return "waveform.badge.magnifyingglass"
        case .menuCurtain: return "menubar.rectangle"
        case .pullRequests: return "arrow.triangle.pull"
        }
    }

    /// The tile behind the symbol in the Extras list.
    var tint: Color {
        switch self {
        case .trackpadGestures: return .blue
        case .dictation: return .purple
        case .meetings: return .red
        case .macBackup: return .teal
        case .glanceFocus: return .indigo
        case .fileTranscription: return .orange
        case .menuCurtain: return .gray
        case .pullRequests: return .green
        }
    }

    /// Whether it watches input or acts on other apps, which takes
    /// Accessibility.
    var needsAccessibility: Bool {
        switch self {
        case .trackpadGestures, .dictation, .glanceFocus, .menuCurtain: return true
        case .meetings, .macBackup, .fileTranscription, .pullRequests: return false
        }
    }

    /// Whether its page asks for Screen Recording at the top while it is
    /// missing: nothing can be filmed without it.
    var needsScreenRecording: Bool {
        switch self {
        case .meetings: return true
        case .trackpadGestures, .dictation, .macBackup, .glanceFocus, .fileTranscription, .menuCurtain, .pullRequests: return false
        }
    }

    /// Whether its page asks for the microphone at the top while it is
    /// missing. Dictation asks on its own page, among its permissions.
    var needsMicrophone: Bool {
        switch self {
        case .meetings: return true
        case .trackpadGestures, .dictation, .macBackup, .glanceFocus, .fileTranscription, .menuCurtain, .pullRequests: return false
        }
    }

    func title(_ text: ForkExtrasStrings) -> String {
        switch self {
        case .trackpadGestures: return text.gesturesTitle
        case .dictation: return text.dictationTitle
        case .meetings: return text.meetingsTitle
        case .macBackup: return text.macBackupTitle
        case .glanceFocus: return text.glanceTitle
        case .fileTranscription: return text.transcribeTitle
        case .menuCurtain: return text.curtainTitle
        case .pullRequests: return text.pullRequestsTitle
        }
    }

    func summary(_ text: ForkExtrasStrings) -> String {
        switch self {
        case .trackpadGestures: return text.gesturesSummary
        case .dictation: return text.dictationSummary
        case .meetings: return text.meetingsSummary
        case .macBackup: return text.macBackupSummary
        case .glanceFocus: return text.glanceSummary
        case .fileTranscription: return text.transcribeSummary
        case .menuCurtain: return text.curtainSummary
        case .pullRequests: return text.pullRequestsSummary
        }
    }

    var isEnabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

    /// Starts or stops what the switch governs, right away.
    func sync() {
        switch self {
        case .trackpadGestures: ForkGestures.sync()
        case .dictation: ForkDictationService.sync()
        case .meetings: ForkMeetingService.sync()
        case .macBackup: ForkMacBackupApp.sync()
        case .glanceFocus: ForkGlance.sync()
        case .fileTranscription: ForkTranscribeQueue.shared.sync()
        case .menuCurtain: ForkMenuCurtain.sync()
        case .pullRequests: ForkPullRequestService.shared.sync()
        }
    }
}
