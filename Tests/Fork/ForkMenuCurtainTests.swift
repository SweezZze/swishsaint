// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import CoreGraphics
import Foundation

enum ForkMenuCurtainTests {
    static func run(_ suite: TestSuite) {
        sides(suite)
        switches(suite)
        geometry(suite)
        settings(suite)
        strings(suite)
        tour(suite)
        tourLayout(suite)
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

    private static func switches(_ suite: TestSuite) {
        let sides = ["hidden.app": true, "shown.app": false, "own.app": true]
        suite.expect(ForkMenuCurtainLayout.toHide(sides: sides, own: "own.app") == ["hidden.app"],
                     "only the apps placed on the left are switched off, never this app")
        suite.expect(ForkMenuCurtainLayout.decodeSides(ForkMenuCurtainLayout.encodeSides(sides)) == sides
                        && ForkMenuCurtainLayout.decodeSides("not json").isEmpty
                        && ForkMenuCurtainLayout.decodeSides(nil).isEmpty,
                     "the remembered sides survive a round trip, and a damaged value reads as none")

        func record(_ bundle: String, _ allowed: Bool?) -> [String: Any] {
            var entry: [String: Any] = ["location": ["bundle": ["_0": bundle]], "menuItemLocations": [1, 2]]
            if let allowed { entry["isAllowed"] = allowed }
            return entry
        }
        let list: [Any] = [record("a.app", true), record("b.app", false), record("c.app", nil),
                           ["bundle": ["_0": "marker.app"]]]
        suite.expect(ForkMenuCurtainTrackedList.switches(list) == ["a.app": true, "b.app": false],
                     "each app's switch is read from its record; a record without one, or a bare marker, has none")
        let off = ForkMenuCurtainTrackedList.setting(false, for: ["a.app", "b.app", "missing.app"], in: list)
        suite.expect(off.changed == ["a.app"]
                        && ForkMenuCurtainTrackedList.switches(off.list) == ["a.app": false, "b.app": false]
                        && ((off.list[0] as? [String: Any])?["menuItemLocations"] as? [Int]) == [1, 2]
                        && off.list.count == list.count,
                     "switching off changes only what was on, keeps every other field and every record")
        let data = ForkMenuCurtainTrackedList.encode(off.list)
        suite.expect(data.flatMap(ForkMenuCurtainTrackedList.decode).map(ForkMenuCurtainTrackedList.switches)
                        == ["a.app": false, "b.app": false],
                     "the list survives the binary round trip macOS stores it in")
        let tracked: Set<String> = ["com.macpaw.CleanMyMac4", "com.macpaw", "x.app"]
        suite.expect(ForkMenuCurtainTrackedList.trackedID(for: "com.macpaw.CleanMyMac4.Menu", among: tracked)
                        == "com.macpaw.CleanMyMac4"
                        && ForkMenuCurtainTrackedList.trackedID(for: "x.app", among: tracked) == "x.app"
                        && ForkMenuCurtainTrackedList.trackedID(for: "x.application", among: tracked) == nil,
                     "a helper is named by the closest app it belongs to, never by a mere common start")
        suite.expect(ForkMenuCurtainAccess(canRead: true, canWrite: true) == .full
                        && ForkMenuCurtainAccess(canRead: true, canWrite: false) == .readOnly
                        && ForkMenuCurtainAccess(canRead: false, canWrite: true) == .none,
                     "a list that reads but refuses changes is never shown as full access")
        suite.expect(ForkMenuCurtainTrackedList.decodeJournal(ForkMenuCurtainTrackedList.encodeJournal(["b", "a"]))
                        == ["a", "b"] && ForkMenuCurtainTrackedList.decodeJournal("{").isEmpty,
                     "the journal of switched off apps survives a round trip")
    }

    private static func geometry(_ suite: TestSuite) {
        suite.expect(ForkMenuCurtainLayout.topLeft(CGRect(x: 10, y: 949, width: 30, height: 33), primaryHeight: 982)
                        == CGRect(x: 10, y: 0, width: 30, height: 33),
                     "an AppKit frame at the top of the screen sits at y 0 for Accessibility")
        suite.expect(ForkMenuCurtainLayout.isInMenuBar(CGPoint(x: 900, y: 10), display: display, barHeight: 33)
                        && !ForkMenuCurtainLayout.isInMenuBar(CGPoint(x: 900, y: 40), display: display, barHeight: 33)
                        && !ForkMenuCurtainLayout.isInMenuBar(CGPoint(x: 1600, y: 10), display: display, barHeight: 33),
                     "only the menu bar's band of the display counts")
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

    private static func tour(_ suite: TestSuite) {
        var state = ForkMenuCurtainTourState()
        suite.expect(state.step == .welcome && state.next() && state.step == .zones && state.next()
                        && state.step == .tryHide, "Next walks the steps in order")
        state.toggled(hidden: false)
        suite.expect(state.step == .tryHide, "a show while nothing is hidden does not move the tour")
        state.toggled(hidden: true)
        suite.expect(state.step == .tryShow, "the person's own click to hide moves on")
        state.failed("nothing on the left")
        suite.expect(state.step == .tryHide && state.note == "nothing on the left",
                     "a hide that did not happen goes back to trying, saying why")
        state.toggled(hidden: true)
        suite.expect(state.step == .tryShow && state.note == nil, "trying again clears the note")
        state.toggled(hidden: false)
        suite.expect(state.step == .done, "the click that shows the icons again ends the practice")
        suite.expect(!state.next(), "past the last step, the tour closes")

        var early = ForkMenuCurtainTourState()
        early.toggled(hidden: true)
        suite.expect(early.step == .tryShow, "a click on the icon at the first step jumps to showing them again")
        var calm = ForkMenuCurtainTourState()
        calm.failed("x")
        suite.expect(calm.step == .welcome && calm.note == nil, "a failure outside the practice changes nothing")
        suite.expect(ForkMenuCurtainTourStep.allCases.count == 5, "five steps, five dots")
    }

    private static func tourLayout(_ suite: TestSuite) {
        let zones = ForkMenuCurtainTourLayout.zones(items: [
            item("left.app", 1000), item("far.left", 900), item("right.app", 1250),
            item("other.row", 600, y: 500), item("other.display", 1700),
        ], toggle: toggle, display: display)
        suite.expect(zones.hidden.minX == 896 && zones.hidden.maxX == toggle.minX,
                     "the hidden zone runs from the leftmost icon to Curtain's")
        suite.expect(zones.visible.minX == toggle.maxX && zones.visible.maxX == 1278,
                     "the visible zone runs from Curtain's icon to the rightmost one on this display")
        suite.expect(zones.hidden.minY == toggle.minY && zones.hidden.height == toggle.height,
                     "both zones sit on the menu bar row")

        let empty = ForkMenuCurtainTourLayout.zones(items: [], toggle: toggle, display: display)
        let shown = ForkMenuCurtainTourLayout.placeholderWidth + ForkMenuCurtainTourLayout.margin
        suite.expect(empty.hidden.width == shown && empty.visible.width == shown,
                     "with no icon read, each zone still shows")
        let edge = CGRect(x: 30, y: 4, width: 31, height: 24)
        let clamped = ForkMenuCurtainTourLayout.zones(items: [], toggle: edge, display: display)
        suite.expect(clamped.hidden.minX == display.minX, "a zone never leaves the display")

        let size = CGSize(width: 340, height: 160)
        let origin = ForkMenuCurtainTourLayout.bubbleOrigin(size: size, under: toggle, display: display)
        suite.expect(origin.y > toggle.maxY && abs(origin.x + size.width / 2 - toggle.midX) < 0.5,
                     "the bubble sits under Curtain's icon, centered on it")
        let right = CGRect(x: 1490, y: 4, width: 20, height: 24)
        let kept = ForkMenuCurtainTourLayout.bubbleOrigin(size: size, under: right, display: display)
        suite.expect(kept.x + size.width <= display.maxX, "near the edge, the bubble stays on screen")

        let locked = ForkMenuCurtainTourLayout.locked(items: [
            item("com.apple.controlcenter", 1000), item("own.app", 950), item("third.party", 900),
            item("com.apple.controlcenter", 1300), item("own.app", 950, y: 500),
        ], toggle: toggle, display: display)
        suite.expect(locked == [CGRect(x: 1000, y: 4, width: 24, height: 24)],
                     "only macOS's icons left of Curtain's get a padlock: this app's and others can be hidden")
        suite.expect(ForkMenuCurtainLayout.isOwnIconOnLeft(CGRect(x: 950, y: 4, width: 24, height: 24),
                                                           toggle: toggle, display: display),
                     "this app's own icon on the left is hidden by itself")
        suite.expect(!ForkMenuCurtainLayout.isOwnIconOnLeft(CGRect(x: 1300, y: 4, width: 24, height: 24),
                                                            toggle: toggle, display: display),
                     "this app's own icon on the right stays")

        let ownersList: [Any] = [
            ["location": ["bundle": ["_0": "com.vendor.App"]], "isAllowed": true,
             "menuItemLocations": [["bundle": ["_0": "com.vendor.App.Helper"]]]],
            ["location": ["bundle": ["_0": "com.local.tool"]], "isAllowed": true,
             "menuItemLocations": [["adhocBinary": ["_0": ["relative": "file:///Users/x/My%20Tool.app/Contents/MacOS/tool"]]]]],
        ]
        let owners = ForkMenuCurtainTrackedList.owners(ownersList)
        suite.expect(owners.bundles["com.vendor.App.Helper"] == "com.vendor.App",
                     "a helper's icon is found under the app that lists it")
        suite.expect(owners.paths["/Users/x/My Tool.app/Contents/MacOS/tool"] == "com.local.tool",
                     "an app signed ad hoc is found by its binary")

        let moved = CGRect(x: toggle.minX + 30, y: toggle.minY, width: toggle.width, height: toggle.height)
        let slid = ForkMenuCurtainTourLayout.following([item("a.app", 1000)], readWith: toggle, now: moved)
        suite.expect(slid.first?.frame.minX == 1030, "the icons read slide with Curtain's icon while the row makes room")
        suite.expect(ForkMenuCurtainTourLayout.following([item("a.app", 1000)], readWith: toggle, now: toggle)
                        .first?.frame.minX == 1000, "a row that did not move stays as read")

        suite.expect(ForkMenuCurtainTourLayout.isOnMenuBar(CGPoint(x: 700, y: 10), toggle: toggle, display: display),
                     "a press on the menu bar lights the zones")
        suite.expect(!ForkMenuCurtainTourLayout.isOnMenuBar(CGPoint(x: 700, y: 300), toggle: toggle, display: display),
                     "a ⌘-click in a window does not")
        suite.expect(!ForkMenuCurtainTourLayout.isOnMenuBar(CGPoint(x: 1700, y: 10), toggle: toggle, display: display),
                     "nor one on another display's menu bar")
    }
}
