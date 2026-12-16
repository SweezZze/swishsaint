// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import SwiftUI

/// Under the switch: where to look, whose pull requests, and the account
/// they are read with.
struct ForkPullRequestSettingsView: View {
    @ObservedObject private var l10n = L10n.shared
    @ObservedObject private var service = ForkPullRequestService.shared
    @AppStorage(ForkDefaultsKey.pullRequestsDisplay) private var display = ForkPullRequestDisplay.fallback.rawValue
    @AppStorage(ForkDefaultsKey.pullRequestsScope) private var scope = ForkPullRequestScope.fallback.rawValue

    private var text: ForkPullRequestStrings { ForkPullRequestStrings.strings(l10n.language) }

    var body: some View {
        Section {
            Picker(text.displayTitle, selection: $display) {
                Text(text.displayPage).tag(ForkPullRequestDisplay.page.rawValue)
                Text(text.displayFooter).tag(ForkPullRequestDisplay.footer.rawValue)
            }
            .onChange(of: display) { _, _ in ForkPullRequestCard.refreshIsland() }
            if ForkPullRequestDisplay(stored: display) == .page {
                caption(text.displayPageHint)
                Button(text.openIslandSettings) {
                    SettingsRouter.shared.request(FeatureSettingsDestination(notch: .module(.pullRequests)))
                }
            } else {
                caption(text.displayFooterHint)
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
