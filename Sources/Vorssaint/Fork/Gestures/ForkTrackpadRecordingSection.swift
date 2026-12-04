// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import SwiftUI

/// The gestures page's diagnostic: one button that records for a while, then
/// says the report is on the clipboard.
struct ForkTrackpadRecordingSection: View {
    @ObservedObject private var recorder = ForkTrackpadRecorder.shared

    private var text: ForkTrackpadRecordingStrings {
        ForkTrackpadRecordingStrings.strings(L10n.shared.language)
    }

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text(text.caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                switch recorder.state {
                case .idle:
                    Button(text.start) { recorder.start() }
                case .recording(let left):
                    HStack(spacing: 10) {
                        ProgressView().controlSize(.small)
                        Text(text.recording(left))
                        Spacer()
                        Button(text.finishNow) { recorder.finish() }
                    }
                case .copied:
                    Label(text.copied, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button(text.copyAgain) { recorder.copyReport() }
                        Button(text.start) { recorder.start() }
                    }
                }
            }
        } header: {
            Text(text.title)
        }
    }
}
