// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import SwiftUI

/// The strip under the open island's pages (seams `notch-pr-footer*`): it
/// stays put while the page above scrolls. The island grows by its height,
/// up to its limit; past it, the page gives way.
enum ForkPullRequestFooter {
    /// Not over the gallery of sections, nor under a capture or a card that
    /// another feature shows there.
    static func isShown(in service: NotchService) -> Bool {
        ForkPullRequestDisplay.current() == .footer && !service.showingSections && !service.modules.isEmpty
            && !(service.selected == .captures && service.captureContent != nil)
    }

    /// The tallest the island may be: the height chosen by hand, or the display's.
    private static func limit(_ geometry: NotchGeometry) -> CGFloat {
        let display = geometry.screen.height - 48 - geometry.quickAccessBottomInset
        return geometry.layout == .custom ? min(geometry.customHeight, display) : display
    }

    private static func room(_ service: NotchService) -> Double {
        let geometry = service.expandedGeometry
        return Double(limit(geometry) - geometry.headerTopInset - geometry.headerChromeHeight)
    }

    static func rows(in service: NotchService) -> Int {
        ForkPullRequestRules.footerRows(count: ForkPullRequestService.shared.items.count, room: room(service))
    }

    private static func height(_ service: NotchService) -> CGFloat {
        CGFloat(ForkPullRequestRules.footerHeight(count: ForkPullRequestService.shared.items.count, room: room(service)))
    }

    /// The open island, strip included.
    static func grown(_ service: NotchService, _ page: () -> CGSize) -> CGSize {
        var size = page()
        guard isShown(in: service) else { return size }
        size.height = max(size.height, min(size.height + height(service), limit(service.expandedGeometry)))
        return size
    }

    /// What the strip leaves of it to the page.
    static func page(_ service: NotchService, _ island: CGSize) -> CGSize {
        guard isShown(in: service) else { return island }
        return CGSize(width: island.width, height: max(0, island.height - height(service)))
    }
}

extension View {
    func forkPullRequestFooter(_ service: NotchService) -> some View {
        modifier(ForkPullRequestFooterModifier(service: service))
    }
}

private struct ForkPullRequestFooterModifier: ViewModifier {
    @ObservedObject var service: NotchService
    @AppStorage(ForkDefaultsKey.pullRequestsEnabled) private var enabled = false
    @AppStorage(ForkDefaultsKey.pullRequestsDisplay) private var display = ForkPullRequestDisplay.fallback.rawValue

    func body(content: Content) -> some View {
        // The page keeps its place in the tree, strip or not: it holds a
        // search, a scroll, a camera.
        VStack(spacing: 0) {
            content
            if ForkPullRequestFooter.isShown(in: service) {
                let rows = ForkPullRequestFooter.rows(in: service)
                ForkPullRequestCard(rows: rows)
                    .frame(width: service.contentSize.width, height: CGFloat(ForkPullRequestRules.cardHeight(rows: rows)))
                    .padding(.top, CGFloat(ForkPullRequestRules.footerSpacing))
                    .onAppear { ForkPullRequestService.shared.pageDidAppear() }
                    .onDisappear { ForkPullRequestService.shared.pageDidDisappear() }
            }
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
                        ForEach(ForkPullRequestRules.recent(service.items).prefix(rows)) { row($0, now: context.date) }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("notch.pullRequests")
    }

    /// GitHub out of reach: of when the lines are.
    private var accessory: String {
        if service.isStale, let date = service.lastUpdated {
            return text.offlineSince(date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: locale)))
        }
        return ""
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

    static func tint(_ stage: ForkPullRequestItem.Stage) -> Color {
        switch stage {
        case .failed, .publishFailed: return .red
        case .noMachine, .conflict: return .orange
        case .ready, .published: return .green
        case .testing, .publishing: return .blue
        case .waiting, .publishQueued, .merged, .draft, .noChecks, .installed: return .secondary
        }
    }

    /// The strip came, went or changed height.
    static func refreshIsland() {
        let island = NotchService.shared
        guard island.presentationWindow != nil else { return }
        island.objectWillChange.send()
        island.refreshPresentation()
    }
}
