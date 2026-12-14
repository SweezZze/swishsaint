// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import SwiftUI

/// The trackpad page's section for the brightness and sound bands: its
/// switch with a drawing of the pad, what each side changes, the bands'
/// width and the speed.
struct ForkTrackpadEdgeSliderSection: View {
    @ObservedObject private var l10n = L10n.shared
    @AppStorage(ForkDefaultsKey.edgeSlidersEnabled) private var enabled = false
    @AppStorage(ForkDefaultsKey.edgeLeftAction) private var left = ForkTrackpadEdgeAction.brightness.rawValue
    @AppStorage(ForkDefaultsKey.edgeRightAction) private var right = ForkTrackpadEdgeAction.volume.rawValue
    @AppStorage(ForkDefaultsKey.edgeBand) private var band = ForkTrackpadEdgeBand.medium.rawValue
    @AppStorage(ForkDefaultsKey.edgeSpeed) private var speed = ForkTrackpadEdgeSpeed.normal.rawValue

    private var text: ForkTrackpadEdgeSliderStrings { ForkTrackpadEdgeSliderStrings.strings(l10n.language) }

    var body: some View {
        Section(text.title) {
            HStack(alignment: .center, spacing: 16) {
                ForkTrackpadEdgeIllustration(
                    band: ForkTrackpadEdgeBand.stored(band).share,
                    left: ForkTrackpadEdgeAction.stored(left, default: .brightness),
                    right: ForkTrackpadEdgeAction.stored(right, default: .volume),
                    isEnabled: enabled)
                    .frame(width: 150, height: 96)
                VStack(alignment: .leading, spacing: 6) {
                    Toggle(text.title, isOn: $enabled)
                    Text(text.caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 2)
            Group {
                Picker(text.left, selection: $left) {
                    ForEach(ForkTrackpadEdgeAction.allCases, id: \.rawValue) { action in
                        Text(text.action(action)).tag(action.rawValue)
                    }
                }
                Picker(text.right, selection: $right) {
                    ForEach(ForkTrackpadEdgeAction.allCases, id: \.rawValue) { action in
                        Text(text.action(action)).tag(action.rawValue)
                    }
                }
                Picker(text.bandTitle, selection: $band) {
                    ForEach(ForkTrackpadEdgeBand.allCases, id: \.rawValue) { width in
                        Text(text.band(width)).tag(width.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                Picker(text.speedTitle, selection: $speed) {
                    ForEach(ForkTrackpadEdgeSpeed.allCases, id: \.rawValue) { pace in
                        Text(text.speed(pace)).tag(pace.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.5)
        }
        .onChange(of: enabled) { _, _ in ForkGestures.sync() }
        .onChange(of: left) { _, _ in ForkGestures.sync() }
        .onChange(of: right) { _, _ in ForkGestures.sync() }
        .onChange(of: band) { _, _ in ForkGestures.sync() }
        .onChange(of: speed) { _, _ in ForkGestures.sync() }
    }
}

/// A trackpad seen from above, its two bands tinted and marked with what
/// they change.
private struct ForkTrackpadEdgeIllustration: View {
    let band: Double
    let left: ForkTrackpadEdgeAction
    let right: ForkTrackpadEdgeAction
    let isEnabled: Bool

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let bandWidth = width * band
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.secondary.opacity(0.12))
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.35), lineWidth: 1)
                HStack(spacing: 0) {
                    strip(left, width: bandWidth)
                    Spacer(minLength: 0)
                    strip(right, width: bandWidth)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: band)
    }

    private func strip(_ action: ForkTrackpadEdgeAction, width: CGFloat) -> some View {
        ZStack {
            Rectangle().fill(action == .none ? Color.clear
                             : (isEnabled ? Color.accentColor : Color.secondary).opacity(0.28))
            if let symbol = symbol(action) {
                VStack(spacing: 4) {
                    Image(systemName: "chevron.up")
                    Image(systemName: symbol)
                    Image(systemName: "chevron.down")
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(isEnabled ? Color.accentColor : Color.secondary)
            }
        }
        .frame(width: width)
    }

    private func symbol(_ action: ForkTrackpadEdgeAction) -> String? {
        switch action {
        case .brightness: return "sun.max.fill"
        case .volume: return "speaker.wave.2.fill"
        case .none: return nil
        }
    }
}
