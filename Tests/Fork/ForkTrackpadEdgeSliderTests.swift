// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

enum ForkTrackpadEdgeSliderTests {
    static func run(_ suite: TestSuite) {
        sliding(suite)
        leftAlone(suite)
        givenUp(suite)
        strays(suite)
        recordedSlides(suite)
        stepper(suite)
        settings(suite)
        strings(suite)
    }

    private static func pair(_ x: Double, _ y: Double, ids: (Int32, Int32) = (1, 2)) -> [ForkTrackpadEdgeTouch] {
        [ForkTrackpadEdgeTouch(id: ids.0, x: x - 0.04, y: y),
         ForkTrackpadEdgeTouch(id: ids.1, x: x + 0.04, y: y)]
    }

    /// Feeds frames and sums what comes out.
    private static func run(_ slider: inout ForkTrackpadEdgeSlider,
                            _ frames: [[ForkTrackpadEdgeTouch]]) -> [ForkTrackpadEdgeAction: Double] {
        var total: [ForkTrackpadEdgeAction: Double] = [:]
        for frame in frames {
            if let change = slider.feed(frame) { total[change.action, default: 0] += change.delta }
        }
        return total
    }

    private static func sliding(_ suite: TestSuite) {
        var slider = ForkTrackpadEdgeSlider()
        let up = run(&slider, [pair(0.1, 0.3), pair(0.1, 0.35), pair(0.1, 0.5), pair(0.1, 0.6)])
        suite.expect(slider.capturesScroll, "a pair landed in the left band holds the scroll")
        suite.expect(abs((up[.brightness] ?? 0) - 0.25 * slider.configuration.gain) < 1e-9,
                     "past the dead zone, the left band raises the brightness by the travel times the gain")
        suite.expect(up[.volume] == nil, "the left band leaves the sound alone")
        _ = slider.feed([])
        suite.expect(!slider.capturesScroll && slider.phase == .idle, "lifting every finger ends the gesture")

        let down = run(&slider, [pair(0.9, 0.8), pair(0.9, 0.7), pair(0.9, 0.5)])
        suite.expect((down[.volume] ?? 0) < 0, "the right band lowers the sound when sliding down")

        var swapped = ForkTrackpadEdgeSlider()
        swapped.configuration.left = .volume
        swapped.configuration.right = .brightness
        let changed = run(&swapped, [pair(0.1, 0.3), pair(0.1, 0.4), pair(0.1, 0.5)])
        suite.expect(changed[.volume] != nil && changed[.brightness] == nil, "the sides follow the settings")
    }

    private static func leftAlone(_ suite: TestSuite) {
        var slider = ForkTrackpadEdgeSlider()
        let middle = run(&slider, [pair(0.5, 0.3), pair(0.5, 0.5), pair(0.5, 0.7)])
        suite.expect(middle.isEmpty && !slider.capturesScroll, "two fingers in the middle scroll as usual")

        _ = slider.feed([])
        let wandered = run(&slider, [pair(0.5, 0.3), pair(0.1, 0.5), pair(0.1, 0.7)])
        suite.expect(wandered.isEmpty && !slider.capturesScroll,
                     "a scroll that wanders into a band stays a scroll: the landing decides")

        _ = slider.feed([])
        slider.configuration.left = .none
        let off = run(&slider, [pair(0.1, 0.3), pair(0.1, 0.6)])
        suite.expect(off.isEmpty && !slider.capturesScroll, "a side set to nothing scrolls as usual")

        var one = ForkTrackpadEdgeSlider()
        let single = run(&one, [[ForkTrackpadEdgeTouch(id: 1, x: 0.1, y: 0.3)],
                                [ForkTrackpadEdgeTouch(id: 1, x: 0.1, y: 0.7)]])
        suite.expect(single.isEmpty && !one.capturesScroll, "one finger moves the pointer, nothing else")

        var three = ForkTrackpadEdgeSlider()
        let triple = run(&three, [pair(0.1, 0.3) + [ForkTrackpadEdgeTouch(id: 3, x: 0.2, y: 0.3)], pair(0.1, 0.6)])
        suite.expect(triple.isEmpty && !three.capturesScroll, "three fingers are the system's")

        var band = ForkTrackpadEdgeSlider()
        band.configuration.band = ForkTrackpadEdgeBand.narrow.share
        _ = band.feed(pair(0.18, 0.3))
        suite.expect(!band.capturesScroll, "a narrow band leaves room for scrolling near the edge")
    }

    private static func givenUp(_ suite: TestSuite) {
        var slider = ForkTrackpadEdgeSlider()
        let sideways = run(&slider, [pair(0.1, 0.4), pair(0.16, 0.41), pair(0.1, 0.7)])
        suite.expect(sideways.isEmpty, "a slide sideways first gives the gesture up")
        suite.expect(slider.capturesScroll, "given up in a band, the scroll stays held until the lift")

        var lifted = ForkTrackpadEdgeSlider()
        _ = run(&lifted, [pair(0.1, 0.3), pair(0.1, 0.5)])
        let after = run(&lifted, [[ForkTrackpadEdgeTouch(id: 1, x: 0.1, y: 0.5)], pair(0.1, 0.6, ids: (1, 4)),
                                  pair(0.1, 0.8, ids: (1, 4))])
        suite.expect(after.isEmpty, "a finger lifted mid-slide ends it until the pad is clear")

        var resting = ForkTrackpadEdgeSlider()
        let still = run(&resting, [pair(0.1, 0.4), pair(0.1, 0.42), pair(0.11, 0.41)])
        suite.expect(still.isEmpty, "fingers resting within the dead zone change nothing")
    }

    /// Seen on a real pad: the palm of the other hand rests in a far corner.
    private static func strays(_ suite: TestSuite) {
        let palm = ForkTrackpadEdgeTouch(id: 40, x: 1.0, y: 0.01)
        var slider = ForkTrackpadEdgeSlider()
        let midway = run(&slider, [pair(0.05, 0.4), pair(0.05, 0.45), pair(0.05, 0.5) + [palm],
                                   pair(0.05, 0.6) + [palm], pair(0.05, 0.7)])
        suite.expect(abs((midway[.brightness] ?? 0) - 0.25 * slider.configuration.gain) < 1e-9,
                     "a palm landing far away mid-slide does not cut it")

        var resting = ForkTrackpadEdgeSlider()
        let fromStart = run(&resting, [pair(0.05, 0.4) + [palm], pair(0.05, 0.5) + [palm], pair(0.05, 0.6) + [palm]])
        suite.expect(fromStart[.brightness] != nil, "a palm already resting does not stop a slide from starting")

        var third = ForkTrackpadEdgeSlider()
        let near = ForkTrackpadEdgeTouch(id: 41, x: 0.2, y: 0.5)
        let joined = run(&third, [pair(0.05, 0.4), pair(0.05, 0.5), pair(0.05, 0.55) + [near], pair(0.05, 0.7) + [near]])
        suite.expect((joined[.brightness] ?? 0) < 0.1 * third.configuration.gain + 1e-9 && third.capturesScroll,
                     "a third finger next to the pair ends the slide, the scroll stays held")

        var stacked = ForkTrackpadEdgeSlider()
        let vertical = [ForkTrackpadEdgeTouch(id: 1, x: 0.02, y: 0.15), ForkTrackpadEdgeTouch(id: 2, x: 0.05, y: 0.37)]
        _ = stacked.feed(vertical)
        suite.expect(stacked.capturesScroll, "two fingers one above the other on the edge count as a pair")

        var hands = ForkTrackpadEdgeSlider()
        _ = hands.feed(pair(0.1, 0.5) + pair(0.9, 0.5, ids: (5, 6)))
        suite.expect(!hands.capturesScroll, "two hands at once are left alone")

        var swapped = ForkTrackpadEdgeSlider()
        let order = run(&swapped, [pair(0.05, 0.4), pair(0.05, 0.5), Array(pair(0.05, 0.6).reversed())])
        suite.expect(abs((order[.brightness] ?? 0) - 0.1 * swapped.configuration.gain) < 1e-9,
                     "the order the pad lists the fingers in does not matter")
    }

    /// Frames recorded on a MacBook while sliding (two fingers stacked on
    /// the left edge, up then down): one direction each way, no jump.
    private static func recordedSlides(_ suite: TestSuite) {
        let ys: [(Double, Double)] = [(0.15, 0.37), (0.16, 0.38), (0.17, 0.39), (0.19, 0.41), (0.22, 0.44),
                                      (0.26, 0.48), (0.31, 0.53), (0.35, 0.57), (0.36, 0.58), (0.33, 0.55),
                                      (0.27, 0.49), (0.2, 0.42), (0.16, 0.38)]
        var slider = ForkTrackpadEdgeSlider()
        var deltas: [Double] = []
        for (a, b) in ys {
            let frame = [ForkTrackpadEdgeTouch(id: 9, x: 0.02, y: a), ForkTrackpadEdgeTouch(id: 10, x: 0.05, y: b)]
            if let change = slider.feed(frame) { deltas.append(change.delta) }
        }
        let gain = slider.configuration.gain
        suite.expect(deltas.allSatisfy { abs($0) <= 0.07 * gain + 1e-9 }, "no frame moves the level more than the fingers moved")
        suite.expect(abs(deltas.reduce(0, +) - (0.27 - 0.30) * gain) < 1e-9,
                     "the level follows the fingers from the moment the slide is recognized")
        var stepper = ForkTrackpadEdgeStepper()
        var steps = 0
        for delta in deltas { steps += stepper.steps(for: delta) }
        suite.expect(abs(steps) <= 2, "up and back down lands near where it started")
    }

    private static func stepper(_ suite: TestSuite) {
        var stepper = ForkTrackpadEdgeStepper()
        let step = ForkTrackpadEdgeStepper.step
        suite.expect(stepper.steps(for: step * 0.6) == 0, "less than a step waits")
        suite.expect(stepper.steps(for: step * 0.6) == 1, "what was left adds up to a step")
        suite.expect(stepper.steps(for: step * 3) == 3, "several steps at once")
        suite.expect(stepper.steps(for: -step * 1.2) == -1, "a turn starts from zero, so it is felt at once")
        suite.expect(stepper.steps(for: .nan) == 0, "a broken value moves nothing")
    }

    private static func settings(_ suite: TestSuite) {
        suite.expect(ForkTrackpadEdgeAction.stored("garbage", default: .volume) == .volume,
                     "an unknown side falls back to its default")
        suite.expect(ForkTrackpadEdgeBand.stored(9) == .medium && ForkTrackpadEdgeSpeed.stored(-1) == .normal,
                     "an unknown width or speed falls back to the middle one")
        suite.expect(ForkTrackpadEdgeBand.allCases.allSatisfy { $0.share > 0 && $0.share < 0.4 },
                     "the bands always leave the middle of the pad to scrolling")
        suite.expect(ForkDefaults.registered[ForkDefaultsKey.edgeSlidersEnabled] as? Bool == false,
                     "the bands are off until turned on")
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = ForkTrackpadEdgeSliderStrings.strings(language)
            let all = Mirror(reflecting: text).children.compactMap { $0.value as? String }
            suite.expect(all.allSatisfy { !$0.isEmpty && !$0.contains("\u{2014}") },
                         "\(language.rawValue): every text present, no em dash")
        }
    }
}
