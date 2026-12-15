// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import SwiftUI

/// Under the switch: where to look, whose pull requests, and the account
/// they are read with.
struct ForkPullRequestSettingsView: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var service = ForkPullRequestService.shared
    @AppStorage(ForkDefaultsKey.pullRequestsScope) private var scope = ForkPullRequestScope.fallback.rawValue

    private var text: ForkPullRequestStrings { ForkPullRequestStrings.strings(l10n.language) }

    var body: some View {
        Section {
            caption(text.whereToLook)
            Button(text.openIslandSettings) {
                SettingsRouter.shared.request(FeatureSettingsDestination(notch: .module(.agents)))
            }
        }
        Section {
            Picker(text.scopeTitle, selection: $scope) {
                Text(text.scopeMine).tag(ForkPullRequestScope.mine.rawValue)
                Text(text.scopeTeam).tag(ForkPullRequestScope.team.rawValue)
            }
            .onChange(of: scope) { _, _ in service.scopeDidChange() }
            if let login = service.login {
                LabeledContent(text.accountTitle, value: login)
            }
            caption(text.accountBody)
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
