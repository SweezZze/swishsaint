// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import CoreGraphics
import Foundation

/// Curtain (« Rideau ») hides the menu bar icons of the apps placed left of
/// its own icon. On macOS 27 an oversized separator no longer pushes icons
/// away (the system drops it or folds the bar behind its « arrow), so the
/// hiding goes through the menu bar allow-list macOS keeps for its exam mode,
/// as Hidden Bar 1.11 does: every app not on the list loses its icons until
/// the list is dropped, and macOS gives them back if this app ends.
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
    static let machineKeys = [ForkDefaultsKey.menuCurtainSections, ForkDefaultsKey.menuCurtainHintShown]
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
    /// What the allow-list keeps without naming it: macOS's own items (clock,
    /// Wi-Fi, Control Center…). Identifiers it does not know are ignored, so
    /// the range covers items a given Mac lacks (0-63 checked on 27.0).
    static let systemItems = Array(0..<64)

    /// Owners of macOS's own items, never sorted by side: the allow-list
    /// keeps them through `systemItems`.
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

    /// The sides remembered so far, updated with a new read. An app missing
    /// from the read (it timed out, or is on another display) keeps its side.
    static func remembering(_ read: [String: Bool], over earlier: [String: Bool]) -> [String: Bool] {
        earlier.merging(read) { _, new in new }
    }

    /// The allow-list while hidden: every running app except those placed on
    /// the left, and always this app (its own icon is the way back). An app
    /// never seen stays visible: hiding it would hide an icon nobody placed.
    static func allowed(running: [String], sides: [String: Bool], own: String?) -> [String] {
        var seen = Set<String>()
        var list: [String] = []
        for bundle in (own.map { [$0] } ?? []) + running where seen.insert(bundle).inserted {
            if bundle != own, sides[bundle] == true { continue }
            list.append(bundle)
        }
        return list
    }

    /// The apps that lose their icons with that list, among those placed.
    static func hiddenApps(running: [String], sides: [String: Bool], own: String?) -> Set<String> {
        Set(running).subtracting(allowed(running: running, sides: sides, own: own))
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

    /// Whether a click (top-left origin) lands on a menu bar item, here the
    /// clock, allowing the item's own padding.
    static func hits(_ point: CGPoint, _ frame: CGRect?) -> Bool {
        guard let frame, frame.width > 0 else { return false }
        return frame.insetBy(dx: -2, dy: -4).contains(point)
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
