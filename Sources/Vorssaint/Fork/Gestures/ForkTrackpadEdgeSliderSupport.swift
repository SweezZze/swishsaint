// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

/// What two fingers sliding up and down a side of the trackpad change.
enum ForkTrackpadEdgeAction: String, CaseIterable, Equatable {
    case brightness
    case volume
    case none

    /// An unknown stored value falls back to the side's default.
    static func stored(_ raw: String?, default fallback: ForkTrackpadEdgeAction) -> ForkTrackpadEdgeAction {
        raw.flatMap(ForkTrackpadEdgeAction.init(rawValue:)) ?? fallback
    }
}

/// How wide each side band is, as a share of the trackpad's width.
enum ForkTrackpadEdgeBand: Int, CaseIterable, Equatable {
    case narrow = 0
    case medium = 1
    case wide = 2

    var share: Double {
        switch self {
        case .narrow: return 0.14
        case .medium: return 0.2
        case .wide: return 0.28
        }
    }

    static func stored(_ raw: Int) -> ForkTrackpadEdgeBand { ForkTrackpadEdgeBand(rawValue: raw) ?? .medium }
}

/// How much of the level a slide over the trackpad's whole height moves.
enum ForkTrackpadEdgeSpeed: Int, CaseIterable, Equatable {
    case slow = 0
    case normal = 1
    case fast = 2

    var gain: Double {
        switch self {
        case .slow: return 0.8
        case .normal: return 1.3
        case .fast: return 2.0
        }
    }

    static func stored(_ raw: Int) -> ForkTrackpadEdgeSpeed { ForkTrackpadEdgeSpeed(rawValue: raw) ?? .normal }
}

/// One finger on the pad, in the pad's normalized space: `x` from the left
/// edge (0) to the right one (1), `y` from the bottom (0) to the top (1).
struct ForkTrackpadEdgeTouch: Equatable {
    var id: Int32
    var x: Double
    var y: Double
}

/// Two fingers that land in a side band and slide up or down change that
/// side's level, as long as they stay down.
///
/// Fed every contact frame of the trackpad. A gesture is decided where the
/// two fingers land: in a band it belongs to this slider until every finger
/// lifts (the page under the pointer does not scroll meanwhile), anywhere
/// else it is left alone entirely. A third finger, or a slide sideways
/// before any up or down, gives the gesture up.
struct ForkTrackpadEdgeSlider: Equatable {
    struct Configuration: Equatable {
        var band = ForkTrackpadEdgeBand.medium.share
        var gain = ForkTrackpadEdgeSpeed.normal.gain
        var left = ForkTrackpadEdgeAction.brightness
        var right = ForkTrackpadEdgeAction.volume
        /// The travel, in pad heights or widths, that tells a slide from a
        /// resting pair of fingers, and up or down from sideways.
        var deadZone = 0.035

        func action(_ side: Side) -> ForkTrackpadEdgeAction { side == .left ? left : right }
    }

    enum Side: Equatable { case left, right }

    enum Phase: Equatable {
        /// No gesture, or one left alone: waits for the pad to be clear.
        case idle
        /// Two fingers landed outside the bands, or with no action on their side.
        case ignored
        /// Two fingers landed in a band and have not moved enough yet.
        case armed(Side, ids: Set<Int32>, start: Point)
        case sliding(Side, ids: Set<Int32>, lastY: Double)
        /// Given up after landing in a band: still holds the scroll back
        /// until the pad is clear.
        case given
    }

    struct Point: Equatable {
        var x: Double
        var y: Double
    }

    var configuration = Configuration()
    private(set) var phase = Phase.idle

    /// While true, the trackpad's scrolling belongs to this gesture.
    var capturesScroll: Bool {
        switch phase {
        case .armed, .sliding, .given: return true
        case .idle, .ignored: return false
        }
    }

    /// A change of level for `action`, in level units (1 is the whole range).
    struct Adjustment: Equatable {
        var action: ForkTrackpadEdgeAction
        var delta: Double
    }

    mutating func feed(_ touches: [ForkTrackpadEdgeTouch]) -> Adjustment? {
        if touches.isEmpty {
            phase = .idle
            return nil
        }
        guard touches.count == 2 else {
            // One finger left, or a third one came: whatever this was ends here.
            switch phase {
            case .armed, .sliding: phase = .given
            case .idle: phase = touches.count > 2 ? .ignored : .idle
            case .ignored, .given: break
            }
            return nil
        }
        let ids = Set(touches.map(\.id))
        let center = Point(x: (touches[0].x + touches[1].x) / 2, y: (touches[0].y + touches[1].y) / 2)
        switch phase {
        case .idle:
            guard let side = side(of: center.x), configuration.action(side) != .none else {
                phase = .ignored
                return nil
            }
            phase = .armed(side, ids: ids, start: center)
            return nil
        case .ignored, .given:
            return nil
        case let .armed(side, armedIDs, start):
            guard armedIDs == ids else {
                phase = .given
                return nil
            }
            let dx = center.x - start.x
            let dy = center.y - start.y
            if abs(dy) >= configuration.deadZone, abs(dy) > abs(dx) {
                phase = .sliding(side, ids: ids, lastY: center.y)
            } else if abs(dx) >= configuration.deadZone, abs(dx) > abs(dy) {
                phase = .given
            }
            return nil
        case let .sliding(side, slidingIDs, lastY):
            guard slidingIDs == ids else {
                phase = .given
                return nil
            }
            phase = .sliding(side, ids: ids, lastY: center.y)
            let delta = (center.y - lastY) * configuration.gain
            guard delta != 0, delta.isFinite else { return nil }
            return Adjustment(action: configuration.action(side), delta: delta)
        }
    }

    private func side(of x: Double) -> Side? {
        if x <= configuration.band { return .left }
        if x >= 1 - configuration.band { return .right }
        return nil
    }
}

/// Turns level changes into whole key steps: macOS moves sound (and, with
/// no display of ours to drive, brightness) by sixty-fourths with Shift and
/// Option held. What is left of a step waits for the next change.
struct ForkTrackpadEdgeStepper: Equatable {
    static let step = 1.0 / 64

    private var pending = 0.0

    /// The steps to take now: positive up, negative down.
    mutating func steps(for delta: Double) -> Int {
        guard delta.isFinite else { return 0 }
        // A change of direction starts from zero, so the turn is felt at once.
        if pending != 0, (pending > 0) != (delta > 0) { pending = 0 }
        pending += delta
        let whole = Int((pending / Self.step).rounded(.towardZero))
        pending -= Double(whole) * Self.step
        return whole
    }

    mutating func reset() { pending = 0 }
}
