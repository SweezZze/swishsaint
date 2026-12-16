// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import SwiftUI

/// The island's « Pull requests » section (⌥⌘U, seams `notch-prs*`): every
/// pull request followed, what needs a hand first, with its bar while
/// something runs and the checks still to finish. Beside the camera, whose
/// to show on the left, Refresh on the right.
struct ForkPullRequestSection: View {
    @ObservedObject var service: NotchService
    let size: CGSize
    @ObservedObject private var pulls = ForkPullRequestService.shared
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(ForkDefaultsKey.pullRequestsScope) private var scope = ForkPullRequestScope.fallback.rawValue
    @Environment(\.notchSettingsPreview) private var preview

    private var text: ForkPullRequestStrings { ForkPullRequestStrings.strings(l10n.language) }
    private var locale: Locale { l10n.language.formattingLocale() }

    /// At launch: the island's own code reaches the section through these
    /// hooks, never by its name.
    static func start() {
        NotchModule.pullRequestsHooks = (
            title: { ForkPullRequestStrings.strings($0).cardTitle },
            summary: { ForkPullRequestStrings.strings(L10n.shared.language).summary },
            isAvailable: { ForkPullRequestDisplay.current(in: $0) == .page })
    }

    var body: some View {
        let items = preview ? Self.samples : pulls.items
        Group {
            if items.isEmpty {
                NotchEmptyView(symbol: "arrow.triangle.pull", message: placeholder)
            } else {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    ScrollView {
                        LazyVStack(spacing: NotchLayout.clipboardCardSpacing) {
                            if pulls.isStale, !preview, let date = pulls.lastUpdated { offline(date) }
                            ForEach(items) { card($0, now: context.date) }
                        }
                        .padding(.bottom, 4)
                    }
                    .scrollIndicators(.automatic)
                    .notchScrollEdgeFade()
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .notchBand(leading: { scopeMenu }, trailing: {
            if preview || pulls.login != nil {
                NotchIconButton(symbol: "arrow.clockwise", title: text.refresh) {
                    if !preview { pulls.refreshNow() }
                }
                .opacity(pulls.isRefreshing ? 0.4 : 1)
            }
        })
        .onAppear { if !preview { pulls.pageDidAppear() } }
        .onDisappear { if !preview { pulls.pageDidDisappear() } }
    }

    private var placeholder: String {
        if pulls.isStale { return text.unreachable }
        return pulls.lastUpdated == nil ? text.loading : text.empty
    }

    private func name(_ scope: ForkPullRequestScope) -> String {
        scope == .mine ? text.scopeMine : text.scopeTeam
    }

    private var scopeMenu: some View {
        let chosen = ForkPullRequestScope(stored: scope)
        return NotchMenuButton(title: name(chosen), items: ForkPullRequestScope.allCases.map { option in
            NotchMenuItem(title: name(option), checked: option == chosen) {
                guard !preview, option != chosen else { return }
                scope = option.rawValue
                pulls.scopeDidChange()
            }
        }, cornerRadius: 9) {
            NotchBandMenuLabel(title: name(chosen))
        }
    }

    private func offline(_ date: Date) -> some View {
        Text(text.offlineSince(date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale))))
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: A pull request

    private func card(_ item: ForkPullRequestItem, now: Date) -> some View {
        let status = text.status(item.stage, now: now, locale: locale)
        let detail = detail(item)
        let tint = ForkPullRequestCard.tint(item.stage)
        return Button {
            guard !preview else { return }
            service.perform { NSWorkspace.shared.open(item.url) }
        } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: ForkPullRequestRules.symbol(item.stage))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(tint)
                    .frame(width: 18, height: 16)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(ForkPullRequestRules.shortTitle(item.title))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(status)
                            .font(.system(size: 11, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(tint == .secondary ? Color.white.opacity(0.7) : tint)
                            .lineLimit(1)
                            .layoutPriority(1)
                    }
                    Text(detail)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if let fraction = ForkPullRequestRules.fraction(item, now: now) { bar(fraction, tint: tint) }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .modifier(NotchControlSurface(cornerRadius: 14))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .help([item.title, detail, status].joined(separator: "\n"))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("#\(item.number), \(item.title)")
        .accessibilityValue([status, detail].joined(separator: ", "))
        .accessibilityHint(text.openHint)
        .accessibilityAddTraits(.isButton)
    }

    private func detail(_ item: ForkPullRequestItem) -> String {
        var parts = ["#\(item.number)", item.author]
        if let left = item.checks?.left, !left.isEmpty {
            parts.append(String(format: text.testsLeft, left.joined(separator: ", ")))
        }
        return parts.joined(separator: " · ")
    }

    private func bar(_ fraction: Double, tint: Color) -> some View {
        GeometryReader { area in
            Capsule(style: .continuous)
                .fill(.white.opacity(0.12))
                .overlay(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(tint == .secondary ? Color.white.opacity(0.5) : tint)
                        .frame(width: max(4, area.size.width * fraction))
                }
        }
        .frame(height: 4)
        .padding(.top, 2)
        .accessibilityHidden(true)
    }

    /// The Settings preview asks GitHub nothing.
    private static let samples: [ForkPullRequestItem] = {
        let url = URL(string: "https://github.com")!
        let now = Date()
        return [
            ForkPullRequestItem(number: 12, title: "feat(island): add a page", author: "louis", url: url,
                                stage: .testing(done: 3, total: 4, eta: now + 900), changedAt: now,
                                checks: .init(done: 3, total: 4, left: ["Build"], runningSince: now - 900)),
            ForkPullRequestItem(number: 11, title: "fix(curtain): keep the icons", author: "louis", url: url,
                                stage: .ready, changedAt: now),
        ]
    }()
}

/// The section's options in the island's Content tab (seam `notch-prs7`):
/// the same choices as the feature's page, never a copy.
struct ForkPullRequestIslandSettings: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(ForkDefaultsKey.pullRequestsScope) private var scope = ForkPullRequestScope.fallback.rawValue

    var body: some View {
        let text = ForkPullRequestStrings.strings(l10n.language)
        SettingsChoiceRow(symbol: "person.2", title: text.scopeTitle, selection: $scope) {
            Text(text.scopeMine).tag(ForkPullRequestScope.mine.rawValue)
            Text(text.scopeTeam).tag(ForkPullRequestScope.team.rawValue)
        }
        .onChange(of: scope) { _, _ in ForkPullRequestService.shared.scopeDidChange() }
        HStack(spacing: 8) {
            Button(text.openFeatureSettings) { ForkSettingsPages.open(.pullRequests) }
        }
        .controlSize(.small)
    }
}
