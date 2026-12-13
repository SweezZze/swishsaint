// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import CoreGraphics
import Foundation

enum ForkMenuCurtainTests {
    static func run(_ suite: TestSuite) {
        sides(suite)
        allowList(suite)
        geometry(suite)
        settings(suite)
        strings(suite)
    }

    private static let display = CGRect(x: 0, y: 0, width: 1512, height: 982)
    private static let toggle = CGRect(x: 1173, y: 4, width: 31, height: 24)

    private static func item(_ bundle: String, _ x: CGFloat, y: CGFloat = 4) -> ForkMenuCurtainItem {
        ForkMenuCurtainItem(bundleID: bundle, frame: CGRect(x: x, y: y, width: 24, height: 24))
    }

    private static func sides(_ suite: TestSuite) {
        let read = ForkMenuCurtainLayout.sides(of: [
            item("left.app", 1000), item("right.app", 1250),
            item("both.app", 1050), item("both.app", 1300),
            item("own.app", 900), item("com.apple.controlcenter", 1100),
            item("other.display", 1600), item("other.row", 1000, y: 500),
        ], toggle: toggle, display: display, own: "own.app")
        suite.expect(read == ["left.app": true, "right.app": false, "both.app": false],
                     "an app is hidden only with every icon left of Curtain's; its own app, macOS's items and icons elsewhere are not sorted")
        suite.expect(ForkMenuCurtainLayout.remembering(["a": false], over: ["a": true, "b": true]) == ["a": false, "b": true],
                     "a new read wins, an app missing from it keeps its side")
    }

    private static func allowList(_ suite: TestSuite) {
        let sides = ["hidden.app": true, "shown.app": false, "own.app": true]
        let allowed = ForkMenuCurtainLayout.allowed(running: ["hidden.app", "shown.app", "new.app", "shown.app"],
                                                    sides: sides, own: "own.app")
        suite.expect(allowed == ["own.app", "shown.app", "new.app"],
                     "the list keeps this app first, the apps on the right and apps never placed, once each")
        suite.expect(ForkMenuCurtainLayout.hiddenApps(running: ["hidden.app", "shown.app"], sides: sides, own: "own.app")
                        == ["hidden.app"],
                     "only the apps placed on the left lose their icons")
        suite.expect(ForkMenuCurtainLayout.hiddenApps(running: ["new.app"], sides: [:], own: nil).isEmpty,
                     "with nothing placed, nothing is hidden")
        suite.expect(ForkMenuCurtainLayout.decodeSides(ForkMenuCurtainLayout.encodeSides(sides)) == sides
                        && ForkMenuCurtainLayout.decodeSides("not json").isEmpty
                        && ForkMenuCurtainLayout.decodeSides(nil).isEmpty,
                     "the remembered sides survive a round trip, and a damaged value reads as none")
    }

    private static func geometry(_ suite: TestSuite) {
        suite.expect(ForkMenuCurtainLayout.topLeft(CGRect(x: 10, y: 949, width: 30, height: 33), primaryHeight: 982)
                        == CGRect(x: 10, y: 0, width: 30, height: 33),
                     "an AppKit frame at the top of the screen sits at y 0 for Accessibility")
        suite.expect(ForkMenuCurtainLayout.isInMenuBar(CGPoint(x: 900, y: 10), display: display, barHeight: 33)
                        && !ForkMenuCurtainLayout.isInMenuBar(CGPoint(x: 900, y: 40), display: display, barHeight: 33)
                        && !ForkMenuCurtainLayout.isInMenuBar(CGPoint(x: 1600, y: 10), display: display, barHeight: 33),
                     "only the menu bar's band of the display counts")
        let clock = CGRect(x: 1400, y: 4, width: 100, height: 24)
        suite.expect(ForkMenuCurtainLayout.hits(CGPoint(x: 1450, y: 10), clock)
                        && ForkMenuCurtainLayout.hits(CGPoint(x: 1399, y: 1), clock)
                        && !ForkMenuCurtainLayout.hits(CGPoint(x: 1300, y: 10), clock)
                        && !ForkMenuCurtainLayout.hits(CGPoint(x: 1450, y: 10), nil),
                     "a click on the clock, its padding included, is told apart; no clock known, no replay")
        suite.expect(ForkMenuCurtainLayout.isEmptySpot(role: "AXMenuBar")
                        && !ForkMenuCurtainLayout.isEmptySpot(role: "AXMenuBarItem")
                        && !ForkMenuCurtainLayout.isEmptySpot(role: nil),
                     "an empty spot is the bar itself, never a menu, an icon or an unknown answer")
        suite.expect(ForkMenuCurtainLayout.hangsFromMenuBar(layer: 101, top: 33, height: 300, statusLevel: 25,
                                                            popUpLevel: 101, displayTops: [0])
                        && !ForkMenuCurtainLayout.hangsFromMenuBar(layer: 0, top: 33, height: 300, statusLevel: 25,
                                                                   popUpLevel: 101, displayTops: [0])
                        && !ForkMenuCurtainLayout.hangsFromMenuBar(layer: 25, top: 0, height: 33, statusLevel: 25,
                                                                   popUpLevel: 101, displayTops: [0])
                        && !ForkMenuCurtainLayout.hangsFromMenuBar(layer: 101, top: 500, height: 300, statusLevel: 25,
                                                                   popUpLevel: 101, displayTops: [0]),
                     "a menu under the bar delays hiding; a window, the bar's own items or a menu lower down do not")
    }

    private static func settings(_ suite: TestSuite) {
        suite.expect(ForkMenuCurtainIcon(stored: "dot") == .dot && ForkMenuCurtainIcon(stored: "?") == .chevron,
                     "an unknown icon style falls back to the chevron")
        suite.expect(ForkMenuCurtainIcon.allCases.allSatisfy { $0.symbol(hidden: true) != $0.symbol(hidden: false) },
                     "every style looks different hidden and shown")
        suite.expect(ForkMenuCurtainRehide.sanitized(30) == 30 && ForkMenuCurtainRehide.sanitized(7) == 10,
                     "an unknown delay falls back to 10 seconds")
        suite.expect(ForkMenuCurtainDefaults.registered.keys.allSatisfy { $0.hasPrefix("fork.menuCurtain.") }
                        && ForkMenuCurtainDefaults.registered[ForkDefaultsKey.menuCurtainEnabled] as? Bool == false
                        && ForkMenuCurtainDefaults.machineKeys.allSatisfy {
                            !ForkDefaults.backupKeys.contains($0) && ForkDefaults.registered[$0] == nil
                        }
                        && ForkMenuCurtainDefaults.registered.keys.allSatisfy { ForkDefaults.backupKeys.contains($0) },
                     "Curtain starts off, its settings go into the backup, the arrangement stays on this Mac")
    }

    private static func strings(_ suite: TestSuite) {
        let all = AppLanguage.allCases.map(ForkMenuCurtainStrings.strings)
        suite.expect(all.allSatisfy { strings in
            Mirror(reflecting: strings).children.allSatisfy {
                guard let value = $0.value as? String else { return false }
                return !value.isEmpty && !value.contains("\u{2014}")
            }
        }, "every Curtain text exists in every language, without an em dash")
        suite.expect(all.allSatisfy { $0.rehide(5).contains("5") && $0.rehide(0) == $0.rehideNever && $0.rehide(60) == $0.rehideMinute },
                     "the delays read in every language")
        suite.expect(Set(all.map(\.howToBody)).count >= AppLanguage.allCases.count - 1,
                     "Curtain is translated (only the two Chinese scripts of Taiwan and Hong Kong may share a text)")
    }
}
