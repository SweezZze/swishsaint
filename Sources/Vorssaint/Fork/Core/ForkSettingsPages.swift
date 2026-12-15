// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Martial

import SwiftUI

/// Each fork feature as a page of its own in the Settings sidebar, beside
/// the official pages (seams `settings`, `settings2`, `settings4`). The
/// official `SettingsPage` only learns `.fork(id)`: the ids, the rows and the
/// views live here, so a new feature takes one more row in
/// `SettingsDirectory` and nothing else.
enum ForkSettingsPages {
    /// The page's row in the sidebar and in the Settings and command bar
    /// search (seam `settings4`). Where the row sits in `SettingsDirectory`
    /// picks its sidebar group: a row of no `AppFeature` in the window and
    /// control pages lands under Mouse & Keyboard, one in the utilities stays
    /// under Utilities.
    static func item(_ feature: ForkFeature, language: AppLanguage) -> SettingsDirectoryItem {
        let text = ForkExtrasStrings.strings(language)
        return SettingsDirectoryItem(page: feature.settingsPage, title: feature.title(text),
                                     icon: feature.symbol, keywords: feature.searchKeywords(language))
    }

    /// Adds the fork pages after the official directory is built, outside
    /// the function extracted by the official tests.
    static func sections(_ official: [(title: String, items: [SettingsDirectoryItem])],
                         language: AppLanguage) -> [(title: String, items: [SettingsDirectoryItem])] {
        ForkSettingsDirectory.inserting(official, mouse: [
            item(.trackpadGestures, language: language),
            item(.glanceFocus, language: language),
        ], utilitiesAfterCapture: [item(.meetings, language: language)], utilitiesAtEnd: [
            item(.dictation, language: language),
            item(.fileTranscription, language: language),
            item(.macBackup, language: language),
            item(.menuCurtain, language: language),
            item(.pullRequests, language: language),
        ], app: [ForkExtrasSettings.directoryItem(language: language)])
    }

    /// The page's content (seam `settings2`). An unknown id, from a newer or
    /// an older build, shows nothing rather than a wrong page.
    @ViewBuilder
    static func page(_ id: String) -> some View {
        if let feature = ForkFeature(pageID: id) {
            ForkFeatureSettingsPage(feature: feature)
                .id(feature)
        }
    }

    /// Shows the feature's page in the Settings window.
    static func open(_ feature: ForkFeature) {
        SettingsRouter.shared.request(FeatureSettingsDestination(feature.settingsPage))
    }
}

extension ForkFeature {
    /// Names the page in `SettingsPage.fork`. Stable: never rename one.
    var pageID: String {
        switch self {
        case .trackpadGestures: return "gestures"
        case .dictation: return "dictation"
        case .meetings: return "meetings"
        case .macBackup: return "macbackup"
        case .glanceFocus: return "glance-focus"
        case .fileTranscription: return "file-transcription"
        case .menuCurtain: return "menu-curtain"
        case .pullRequests: return "pull-requests"
        }
    }

    init?(pageID: String) {
        guard let feature = Self.allCases.first(where: { $0.pageID == pageID }) else { return nil }
        self = feature
    }

    var settingsPage: SettingsPage { .fork(pageID) }

    /// What a search for the feature may type, in the person's language.
    func searchKeywords(_ language: AppLanguage) -> [String] {
        let text = ForkExtrasStrings.strings(language)
        switch self {
        case .trackpadGestures:
            let gestures = FeatureStrings.forkTrackpadGestures(language)
            return [text.gesturesSummary, gestures.enable, gestures.caption, "trackpad"]
        case .dictation:
            let dictation = ForkDictationStrings.strings(language)
            return [text.dictationSummary, dictation.languageTitle, dictation.vocabularyTitle,
                    dictation.replacementsTitle, dictation.soundsTitle]
        case .meetings:
            let meetings = ForkMeetingStrings.strings(language)
            return [text.meetingsSummary, meetings.searchKeywords, meetings.shortcutTitle, meetings.captureTitle,
                    meetings.libraryTitle]
        case .macBackup:
            let backup = ForkMacBackupStrings.strings(language)
            return [text.macBackupSummary, backup.islandTitle, backup.restore, backup.openBackups,
                    ForkMacBackupIslandStrings.strings(language).barKeywords,
                    "backup", "kopia", "restore", "nas", "s3", "minio", "time machine"]
        case .glanceFocus:
            return [text.glanceSummary, "glance", "gaze", "head", "camera", "focus", "webcam"]
        case .fileTranscription:
            let transcribe = ForkTranscribeStrings.strings(language)
            return [text.transcribeSummary, transcribe.barKeywords, ForkTranscribeStrings.enUS.barKeywords,
                    "whisper", "mp3", "m4a", "wav", "mp4"]
        case .menuCurtain:
            let curtain = ForkMenuCurtainStrings.strings(language)
            return [text.curtainSummary, curtain.howToTitle, curtain.iconTitle, curtain.rehideTitle,
                    ForkMenuCurtainStrings.enUS.title, "menu bar", "hidden bar", "ice", "bartender"]
        case .pullRequests:
            return [text.pullRequestsSummary, "github", "pull request", "pr", "merge", "ci"]
        }
    }
}

/// One feature's page: its switch at the top, as on the official pages,
/// Accessibility when it is missing, then the feature's settings.
struct ForkFeatureSettingsPage: View {
    let feature: ForkFeature

    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var permissions = Permissions.shared

    private var text: ForkExtrasStrings { ForkExtrasStrings.strings(l10n.language) }

    var body: some View {
        Form {
            // The gestures' own card already carries their switch.
            if feature != .trackpadGestures {
                Section {
                    ForkFeatureToggle(feature: feature, text: text)
                }
            }

            if feature.needsAccessibility && !permissions.accessibility {
                Section(l10n.s.permissionRequired) {
                    PermissionRow(kind: .accessibility)
                }
            }

            if missesScreenRecording || missesMicrophone {
                Section(l10n.s.permissionRequired) {
                    if missesScreenRecording {
                        PermissionRow(kind: .screenRecording)
                    }
                    if missesMicrophone {
                        PermissionRow(kind: .microphone)
                    }
                }
            }

            content
        }
        .formStyle(.grouped)
    }

    private var missesScreenRecording: Bool { feature.needsScreenRecording && !permissions.screenRecording }
    private var missesMicrophone: Bool { feature.needsMicrophone && permissions.microphone != .granted }

    @ViewBuilder
    private var content: some View {
        switch feature {
        case .trackpadGestures:
            ForkTrackpadSettingsSections(text: FeatureStrings.forkTrackpadGestures(l10n.language),
                                         layoutText: FeatureStrings.windowLayout(l10n.language))
            Section {
                HStack(alignment: .firstTextBaseline) {
                    Text(text.sharedSettings)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button(FeatureStrings.windowLayout(l10n.language).title) {
                        SettingsRouter.shared.request(FeatureSettingsDestination(.windowLayout))
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }
        case .dictation:
            ForkDictationSettingsSection(title: text.dictationTitle)
        case .meetings:
            ForkMeetingSettings()
        case .macBackup:
            ForkMacBackupSettingsView()
        case .glanceFocus:
            ForkGlanceSettingsView()
        case .fileTranscription:
            ForkTranscribeSettingsView()
        case .menuCurtain:
            ForkMenuCurtainSettingsView()
        case .pullRequests:
            ForkPullRequestSettingsView()
        }
    }
}

/// The switch at the top of a feature's page.
struct ForkFeatureToggle: View {
    let feature: ForkFeature
    let text: ForkExtrasStrings
    @AppStorage private var isOn: Bool

    init(feature: ForkFeature, text: ForkExtrasStrings) {
        self.feature = feature
        self.text = text
        _isOn = AppStorage(wrappedValue: false, feature.enabledKey)
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(feature.title(text))
                    Text(feature.summary(text))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: feature.symbol)
            }
        }
        .onChange(of: isOn) { _, _ in feature.sync() }
    }
}
