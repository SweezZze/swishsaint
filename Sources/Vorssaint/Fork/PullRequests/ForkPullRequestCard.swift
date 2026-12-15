// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import SwiftUI

/// The island's AI page with the pull requests under the usage cards (seam
/// `notch-agents-pr`). Switched off, it is the official page untouched.
struct ForkPullRequestPage<Usage: View>: View {
    let size: CGSize
    @ViewBuilder let usage: (CGSize) -> Usage
    @AppStorage(ForkDefaultsKey.pullRequestsEnabled) private var enabled = false
    @ObservedObject private var service = ForkPullRequestService.shared

    var body: some View {
        if enabled {
            let rows = ForkPullRequestRules.rows(count: service.items.count, pageHeight: Double(size.height),
                                                 spacing: Double(NotchAgentSupport.spacing))
            let height = CGFloat(ForkPullRequestRules.cardHeight(rows: rows))
            VStack(spacing: NotchAgentSupport.spacing) {
                usage(CGSize(width: size.width, height: max(0, size.height - height - NotchAgentSupport.spacing)))
                ForkPullRequestCard(rows: rows)
                    .frame(width: size.width, height: height)
            }
            .onAppear { service.pageDidAppear() }
            .onDisappear { service.pageDidDisappear() }
        } else {
            usage(size)
        }
    }
}

/// Each pull request on a line: where it stands, and how long is left when
/// that can be known. A click opens it on GitHub.
struct ForkPullRequestCard: View {
    let rows: Int
    @ObservedObject private var service = ForkPullRequestService.shared
    @ObservedObject private var l10n = L10n.shared

    private var text: ForkPullRequestStrings { ForkPullRequestStrings.strings(l10n.language) }
    private var locale: Locale { l10n.language.formattingLocale() }

    var body: some View {
        NotchAgentCardChrome {
            TimelineView(.periodic(from: .now, by: 30)) { context in
                VStack(alignment: .leading, spacing: 0) {
                    NotchAgentCardHeader(title: text.cardTitle, symbol: "arrow.triangle.pull") {
                        Text(accessory)
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .frame(height: CGFloat(ForkPullRequestRules.headerHeight), alignment: .top)
                    if service.items.isEmpty {
                        Text(placeholder)
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(height: CGFloat(ForkPullRequestRules.rowHeight))
                    } else {
                        ForEach(service.items.prefix(rows)) { row($0, now: context.date) }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("notch.pullRequests")
    }

    /// GitHub out of reach, then those there was no room for.
    private var accessory: String {
        if service.isStale, let date = service.lastUpdated {
            return text.offlineSince(date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)))
        }
        let hidden = service.items.count - rows
        return hidden > 0 ? "+\(hidden)" : ""
    }

    private var placeholder: String {
        if service.isStale { return text.unreachable }
        return service.lastUpdated == nil ? text.loading : text.empty
    }

    private func row(_ item: ForkPullRequestItem, now: Date) -> some View {
        let status = text.status(item.stage, now: now, locale: locale)
        return Button {
            NotchService.shared.perform { NSWorkspace.shared.open(item.url) }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: ForkPullRequestRules.symbol(item.stage))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Self.tint(item.stage))
                    .frame(width: 15)
                Text(verbatim: "#\(item.number)")
                    .font(.system(size: 10.5, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.9))
                    .fixedSize()
                Text(ForkPullRequestRules.shortTitle(item.title))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(status)
                    .font(.system(size: 10.5, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .layoutPriority(1)
            }
            .frame(height: CGFloat(ForkPullRequestRules.rowHeight))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help([item.title, item.author, status].joined(separator: "\n"))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("#\(item.number), \(item.title)")
        .accessibilityValue(status)
        .accessibilityHint(text.openHint)
        .accessibilityAddTraits(.isButton)
    }

    private static func tint(_ stage: ForkPullRequestItem.Stage) -> Color {
        switch stage {
        case .failed, .publishFailed: return .red
        case .noMachine, .conflict: return .orange
        case .ready, .published: return .green
        case .testing, .publishing: return .blue
        case .waiting, .publishQueued, .merged, .draft, .noChecks: return .secondary
        }
    }

    // MARK: The page's height

    /// The AI page as tall as its usage cards and this one (seam
    /// `notch-agents-pr2`). Nil, while the logs are first read, stays nil:
    /// the page then fills the island.
    static func pageHeight(_ usage: CGFloat?) -> CGFloat? {
        guard let usage, ForkPullRequestService.shared.isEnabled else { return usage }
        return (usage > 0 ? usage : NotchLayout.emptyHeight) + NotchAgentSupport.spacing
            + CGFloat(ForkPullRequestRules.cardHeight(rows: ForkPullRequestService.shared.items.count))
    }

    /// The card came, went or changed height.
    static func refreshIsland() {
        let island = NotchService.shared
        guard island.presentationWindow != nil else { return }
        island.objectWillChange.send()
        island.refreshPresentation()
    }
}
