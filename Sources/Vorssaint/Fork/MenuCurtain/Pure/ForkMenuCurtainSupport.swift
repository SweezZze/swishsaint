// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import CoreGraphics
import Foundation

/// Curtain (« Rideau ») hides the menu bar icons of the apps placed left of
/// its own icon. On macOS 27 an oversized separator no longer pushes icons
/// away (the system drops it or folds the bar behind its « arrow), and the
/// exam mode allow-list Hidden Bar 1.11 uses also shuts Notification Center.
/// So Curtain flips each app's own switch, the one of System Settings › Menu
/// Bar (Control Center's `trackedApplications`), as Thaw's Native hiding does,
/// and keeps a journal of what it switched off to always switch it back on.
extension ForkDefaultsKey {
    static let menuCurtainEnabled = "fork.menuCurtain.enabled"
    /// `ForkMenuCurtainIcon`.
    static let menuCurtainIcon = "fork.menuCurtain.icon"
    /// 0: never; otherwise the seconds before shown icons hide again.
    static let menuCurtainRehideSeconds = "fork.menuCurtain.rehideSeconds"
    static let menuCurtainHideAtLaunch = "fork.menuCurtain.hideAtLaunch"
    /// A click on an empty spot of the menu bar shows or hides the icons.
    static let menuCurtainEmptyClick = "fork.menuCurtain.emptyClick"

    // MARK: Machine state (never registered, never exported)

    /// JSON `[bundle id: hidden]`: where each app's icons were last seen, so
    /// an app read while the icons were hidden keeps its side.
    static let menuCurtainSections = "fork.menuCurtain.sections"
    /// The first-use explanation was shown under the icon.
    static let menuCurtainHintShown = "fork.menuCurtain.hintShown"
    /// The bookmark to Control Center's app list, picked by the person.
    static let menuCurtainAppListBookmark = "fork.menuCurtain.appListBookmark"
    /// JSON `[bundle id]`: the apps Curtain switched off, to switch back on.
    static let menuCurtainSwitchedOff = "fork.menuCurtain.switchedOff"
}

enum ForkMenuCurtainDefaults {
    static let registered: [String: Any] = [
        ForkDefaultsKey.menuCurtainEnabled: false,
        ForkDefaultsKey.menuCurtainIcon: ForkMenuCurtainIcon.fallback.rawValue,
        ForkDefaultsKey.menuCurtainRehideSeconds: ForkMenuCurtainRehide.fallback,
        ForkDefaultsKey.menuCurtainHideAtLaunch: true,
        ForkDefaultsKey.menuCurtainEmptyClick: false,
    ]

    /// The arrangement belongs to this Mac's menu bar, not to the person.
    static let machineKeys = [ForkDefaultsKey.menuCurtainSections, ForkDefaultsKey.menuCurtainHintShown,
                              ForkDefaultsKey.menuCurtainAppListBookmark, ForkDefaultsKey.menuCurtainSwitchedOff]
}

/// The look of Curtain's own icon. Each style has a symbol for « icons
/// hidden » and one for « icons shown ».
enum ForkMenuCurtainIcon: String, CaseIterable, Identifiable {
    case chevron, dot, ellipsis, eye, doubleChevron

    static let fallback = ForkMenuCurtainIcon.chevron

    var id: String { rawValue }

    init(stored: String) {
        self = ForkMenuCurtainIcon(rawValue: stored) ?? .fallback
    }

    /// Hidden icons sit on the left, so a hidden state points there.
    func symbol(hidden: Bool) -> String {
        switch self {
        case .chevron: return hidden ? "chevron.left" : "chevron.right"
        case .dot: return hidden ? "circle.fill" : "circle"
        case .ellipsis: return hidden ? "ellipsis.circle" : "ellipsis.circle.fill"
        case .eye: return hidden ? "eye.slash" : "eye"
        case .doubleChevron: return hidden ? "chevron.left.2" : "chevron.right.2"
        }
    }

    /// A dot drawn at the chevron's size would look like a button.
    var pointSize: CGFloat {
        switch self {
        case .dot: return 8
        case .chevron, .doubleChevron: return 13
        case .ellipsis, .eye: return 14
        }
    }
}

enum ForkMenuCurtainRehide {
    static let choices = [0, 5, 10, 30, 60]
    static let fallback = 10

    static func sanitized(_ seconds: Int) -> Int {
        choices.contains(seconds) ? seconds : fallback
    }
}

/// One menu bar icon of another app, in global coordinates with a top-left
/// origin, as Accessibility gives them.
struct ForkMenuCurtainItem: Equatable {
    let bundleID: String
    let frame: CGRect
}

enum ForkMenuCurtainLayout {
    /// Owners of macOS's own items, never sorted by side: their switch is
    /// not in the list, and they always stay.
    static let systemOwners: Set<String> = ["com.apple.MenuBarAgent", "com.apple.controlcenter"]

    /// Which side of Curtain's icon each app's icons are on. Only icons in the
    /// same menu bar as Curtain's (same display, same row) count; an app with
    /// an icon on the right stays visible, as one icon cannot hide alone.
    static func sides(of items: [ForkMenuCurtainItem], toggle: CGRect, display: CGRect,
                      own: String?) -> [String: Bool] {
        var hidden: [String: Bool] = [:]
        for item in items where item.bundleID != own && !systemOwners.contains(item.bundleID) {
            let frame = item.frame
            guard frame.width > 0, frame.midX >= display.minX, frame.midX <= display.maxX,
                  abs(frame.midY - toggle.midY) <= max(toggle.height, 8) else { continue }
            let left = frame.midX < toggle.midX
            hidden[item.bundleID] = (hidden[item.bundleID] ?? true) && left
        }
        return hidden
    }

    /// Whether any icon sits left of Curtain's in its row, macOS's own included.
    static func hasIconsOnLeft(_ items: [ForkMenuCurtainItem], toggle: CGRect, display: CGRect) -> Bool {
        items.contains { item in
            let frame = item.frame
            return frame.width > 0 && frame.midX >= display.minX && frame.midX <= display.maxX
                && abs(frame.midY - toggle.midY) <= max(toggle.height, 8) && frame.maxX <= toggle.minX + 1
        }
    }

    /// The sides remembered so far, updated with a new read. An app missing
    /// from the read (it timed out, or is on another display) keeps its side.
    static func remembering(_ read: [String: Bool], over earlier: [String: Bool]) -> [String: Bool] {
        earlier.merging(read) { _, new in new }
    }

    /// The apps to switch off: placed on the left, never this app.
    static func toHide(sides: [String: Bool], own: String?) -> Set<String> {
        Set(sides.filter { $0.value && $0.key != own }.map(\.key))
    }

    static func decodeSides(_ json: String?) -> [String: Bool] {
        guard let data = json?.data(using: .utf8),
              let sides = try? JSONDecoder().decode([String: Bool].self, from: data) else { return [:] }
        return sides
    }

    static func encodeSides(_ sides: [String: Bool]) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(sides) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }

    /// An AppKit frame (bottom-left origin) in Accessibility's coordinates,
    /// given the primary display's height.
    static func topLeft(_ frame: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: frame.minX, y: primaryHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    /// Whether a point (top-left origin) is in the menu bar band of a display.
    static func isInMenuBar(_ point: CGPoint, display: CGRect, barHeight: CGFloat) -> Bool {
        point.x >= display.minX && point.x < display.maxX
            && point.y >= display.minY && point.y < display.minY + barHeight
    }

    /// The role Accessibility reports at an empty spot of the menu bar: the
    /// bar itself, not one of its menus or icons.
    static func isEmptySpot(role: String?) -> Bool {
        role == "AXMenuBar"
    }

    /// Whether a window is a menu or a panel opened from the menu bar: at a
    /// status-to-menu level, taller than the bar, its top at a display's top.
    static func hangsFromMenuBar(layer: Int, top: CGFloat, height: CGFloat, statusLevel: Int, popUpLevel: Int,
                                 displayTops: [CGFloat]) -> Bool {
        guard layer >= statusLevel, layer <= popUpLevel, height > 40 else { return false }
        return displayTops.contains { abs(top - $0) <= 60 }
    }
}

/// How far macOS lets Curtain into Control Center's app list.
enum ForkMenuCurtainAccess: Equatable {
    /// The list cannot be read.
    case none
    /// The list reads, but macOS refuses changes: nothing can hide yet.
    case readOnly
    /// The list reads and takes changes.
    case full

    init(canRead: Bool, canWrite: Bool) {
        self = !canRead ? .none : (canWrite ? .full : .readOnly)
    }
}

/// Control Center's app list, the switches of System Settings › Menu Bar: an
/// array of records `{location: {bundle: {_0: id}}, isAllowed: Bool, …}`,
/// stored as a binary property list inside the `trackedApplications` value.
enum ForkMenuCurtainTrackedList {
    static func decode(_ data: Data) -> [Any]? {
        try? PropertyListSerialization.propertyList(from: data, format: nil) as? [Any]
    }

    static func encode(_ list: [Any]) -> Data? {
        try? PropertyListSerialization.data(fromPropertyList: list, format: .binary, options: 0)
    }

    static func bundle(of entry: Any) -> String? {
        guard let record = entry as? [String: Any], let location = record["location"] as? [String: Any],
              let bundle = location["bundle"] as? [String: Any] else { return nil }
        return bundle["_0"] as? String
    }

    /// Each app's switch, for the records that carry one.
    static func switches(_ list: [Any]) -> [String: Bool] {
        var result: [String: Bool] = [:]
        for entry in list {
            guard let bundle = bundle(of: entry), let allowed = (entry as? [String: Any])?["isAllowed"] as? Bool
            else { continue }
            result[bundle] = allowed
        }
        return result
    }

    /// The list with these apps' switches set, and the apps actually changed.
    /// Every other field of a record is kept as macOS wrote it.
    static func setting(_ allowed: Bool, for bundles: Set<String>, in list: [Any]) -> (list: [Any], changed: Set<String>) {
        var changed = Set<String>()
        let updated: [Any] = list.map { entry in
            guard let bundle = bundle(of: entry), bundles.contains(bundle),
                  var record = entry as? [String: Any], record["isAllowed"] as? Bool != allowed else { return entry }
            record["isAllowed"] = allowed
            changed.insert(bundle)
            return record
        }
        return (updated, changed)
    }

    /// Who owns each menu bar item, as macOS recorded it in `menuItemLocations`:
    /// an item's own bundle, or the binary of an app signed ad hoc, to its
    /// record's app. An app whose icon comes from a helper with another name
    /// (FortiClient's VPN under its agent) is found this way.
    static func owners(_ list: [Any]) -> (bundles: [String: String], paths: [String: String]) {
        var bundles: [String: String] = [:]
        var paths: [String: String] = [:]
        for entry in list {
            guard let owner = bundle(of: entry), let record = entry as? [String: Any],
                  let items = record["menuItemLocations"] as? [[String: Any]] else { continue }
            for item in items {
                if let id = (item["bundle"] as? [String: Any])?["_0"] as? String {
                    bundles[id] = owner
                }
                if let binary = (item["adhocBinary"] as? [String: Any])?["_0"] as? [String: Any],
                   let relative = binary["relative"] as? String, let url = URL(string: relative), url.isFileURL {
                    paths[url.standardizedFileURL.path] = owner
                }
            }
        }
        return (bundles, paths)
    }

    /// The record's name for a running bundle: itself, or the app it lives
    /// in when it is a helper (`com.macpaw.CleanMyMac4.Menu` is listed as
    /// `com.macpaw.CleanMyMac4`).
    static func trackedID(for bundle: String, among tracked: Set<String>) -> String? {
        if tracked.contains(bundle) { return bundle }
        return tracked.filter { bundle.hasPrefix($0 + ".") }.max { $0.count < $1.count }
    }

    static func decodeJournal(_ json: String?) -> Set<String> {
        guard let data = json?.data(using: .utf8), let list = try? JSONDecoder().decode([String].self, from: data)
        else { return [] }
        return Set(list)
    }

    static func encodeJournal(_ bundles: Set<String>) -> String {
        guard let data = try? JSONEncoder().encode(bundles.sorted()) else { return "[]" }
        return String(decoding: data, as: UTF8.self)
    }
}
