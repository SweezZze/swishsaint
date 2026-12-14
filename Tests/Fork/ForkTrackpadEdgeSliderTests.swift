// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import Foundation

enum ForkTrackpadEdgeSliderTests {
    static func run(_ suite: TestSuite) {
        sliding(suite)
        leftAlone(suite)
        givenUp(suite)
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
