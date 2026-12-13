// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import SwiftUI

/// Curtain's page, under its switch: how to place the icons, the icon's
/// look, then when the icons hide again and what a click on the bar does.
struct ForkMenuCurtainSettingsView: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(ForkDefaultsKey.menuCurtainIcon) private var icon = ForkMenuCurtainIcon.fallback.rawValue
    @AppStorage(ForkDefaultsKey.menuCurtainRehideSeconds) private var rehideSeconds = ForkMenuCurtainRehide.fallback
    @AppStorage(ForkDefaultsKey.menuCurtainHideAtLaunch) private var hideAtLaunch = true
    @AppStorage(ForkDefaultsKey.menuCurtainEmptyClick) private var emptyClick = false
    @State private var hasAccess = ForkMenuCurtainAppList.hasAccess

    private var text: ForkMenuCurtainStrings { ForkMenuCurtainStrings.strings(l10n.language) }

    var body: some View {
        Group {
            if !ForkMenuCurtain.isSupported {
                Section {
                    Label(text.unavailable, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.secondary)
                }
            }

            Section(text.accessTitle) {
                HStack(alignment: .firstTextBaseline) {
                    Text(text.accessBody)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    if hasAccess {
                        Label(text.accessGranted, systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .fixedSize()
                    } else {
                        Button(text.accessButton) {
                            hasAccess = ForkMenuCurtainAppList.requestAccess(message: text.panelMessage,
                                                                             prompt: text.panelPrompt)
                        }
                        .fixedSize()
                    }
                }
            }
            .onAppear { hasAccess = ForkMenuCurtainAppList.hasAccess }

            Section(text.howToTitle) {
                Text(text.howToBody)
                    .fixedSize(horizontal: false, vertical: true)
                Text(text.limits)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section {
                Picker(text.iconTitle, selection: $icon) {
                    ForEach(ForkMenuCurtainIcon.allCases) { style in
                        Label(name(style), systemImage: style.symbol(hidden: true))
                            .tag(style.rawValue)
                    }
                }
            }

            Section(text.behaviorTitle) {
                Picker(text.rehideTitle, selection: $rehideSeconds) {
                    ForEach(ForkMenuCurtainRehide.choices, id: \.self) { seconds in
                        Text(text.rehide(seconds)).tag(seconds)
                    }
                }
                Toggle(text.hideAtLaunch, isOn: $hideAtLaunch)
                Toggle(isOn: $emptyClick) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(text.emptyClick)
                        Text(text.emptyClickDetail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private func name(_ style: ForkMenuCurtainIcon) -> String {
        switch style {
        case .chevron: return text.iconChevron
        case .dot: return text.iconDot
        case .ellipsis: return text.iconEllipsis
        case .eye: return text.iconEye
        case .doubleChevron: return text.iconDoubleChevron
        }
    }
}
