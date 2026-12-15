// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import CoreGraphics
import Foundation

/// The guided tour shown the first time Curtain is on: what the icon is,
/// its two zones, then the person hides and shows the icons themselves.
enum ForkMenuCurtainTourStep: Int, CaseIterable, Equatable {
    case welcome
    case zones
    /// Waits for the person's own click on the icon.
    case tryHide
    /// Waits for the click that brings the icons back.
    case tryShow
    case done
}

/// Where the tour is. The clicks on the icon move it on by themselves; the
/// bubble's Next button moves it on too, so nobody gets stuck.
struct ForkMenuCurtainTourState: Equatable {
    private(set) var step = ForkMenuCurtainTourStep.welcome
    /// Shown in the bubble in place of the step's text: why the click did
    /// not hide anything (nothing on the left yet, access missing…).
    private(set) var note: String?

    /// False once past the last step: the tour closes.
    mutating func next() -> Bool {
        note = nil
        guard let following = ForkMenuCurtainTourStep(rawValue: step.rawValue + 1) else { return false }
        step = following
        return true
    }

    /// The person clicked the icon: hiding now when `hidden`.
    mutating func toggled(hidden: Bool) {
        if hidden, step.rawValue < ForkMenuCurtainTourStep.tryShow.rawValue {
            step = .tryShow
            note = nil
        } else if !hidden, step == .tryShow {
            step = .done
            note = nil
        }
    }

    /// The hide just asked for did not happen: back to trying, with why.
    mutating func failed(_ message: String?) {
        guard step == .tryShow || step == .tryHide else { return }
        step = .tryHide
        note = message
    }
}

/// Where the tour draws, in screen coordinates with a top-left origin, like
/// the icons' frames.
enum ForkMenuCurtainTourLayout {
    /// With no icon read on a side, the zone still shows this wide.
    static let placeholderWidth: CGFloat = 96
    static let margin: CGFloat = 4

    /// The zone whose icons get hidden (left of the toggle) and the one that
    /// always stays (right of it), from the icons in the toggle's row.
    static func zones(items: [ForkMenuCurtainItem], toggle: CGRect,
                      display: CGRect) -> (hidden: CGRect, visible: CGRect) {
        let row: [CGRect] = items.map(\.frame).filter { inRow($0, toggle: toggle, display: display) }
        let lefts: [CGFloat] = row.filter { $0.midX < toggle.midX }.map { $0.minX }
        let rights: [CGFloat] = row.filter { $0.midX > toggle.midX }.map { $0.maxX }
        let leftEdge = lefts.min() ?? toggle.minX - placeholderWidth
        let rightEdge = rights.max() ?? min(toggle.maxX + placeholderWidth, display.maxX)
        let top = toggle.minY
        let height = toggle.height
        let hiddenMinX = max(leftEdge - margin, display.minX)
        let visibleMaxX = min(rightEdge + margin, display.maxX)
        return (CGRect(x: hiddenMinX, y: top, width: max(toggle.minX - hiddenMinX, 0), height: height),
                CGRect(x: toggle.maxX, y: top, width: max(visibleMaxX - toggle.maxX, 0), height: height))
    }

    /// The icons left of the toggle that stay whatever their side: macOS's
    /// own (no switch of their own) and this app's (the toggle is one of them).
    /// macOS's own icons on the hidden side: they have no switch, so they stay.
    static func locked(items: [ForkMenuCurtainItem], toggle: CGRect, display: CGRect) -> [CGRect] {
        items.filter { item in
            ForkMenuCurtainLayout.systemOwners.contains(item.bundleID)
                && inRow(item.frame, toggle: toggle, display: display) && item.frame.midX < toggle.midX
        }.map(\.frame)
    }

    /// The icons as read a moment ago, slid with the toggle since: macOS
    /// moves the whole row to make room for an icon being dragged.
    static func following(_ items: [ForkMenuCurtainItem], readWith old: CGRect,
                          now toggle: CGRect) -> [ForkMenuCurtainItem] {
        let dx = toggle.minX - old.minX
        guard dx != 0 else { return items }
        return items.map { ForkMenuCurtainItem(bundleID: $0.bundleID, frame: $0.frame.offsetBy(dx: dx, dy: 0)) }
    }

    /// A press on the menu bar of the toggle's display (top-left origin).
    static func isOnMenuBar(_ point: CGPoint, toggle: CGRect, display: CGRect) -> Bool {
        point.x >= display.minX && point.x <= display.maxX
            && point.y >= display.minY && point.y <= toggle.maxY + 2
    }

    private static func inRow(_ frame: CGRect, toggle: CGRect, display: CGRect) -> Bool {
        guard frame.width > 0, abs(frame.midY - toggle.midY) <= max(toggle.height, 8) else { return false }
        guard frame.midX >= display.minX, frame.midX <= display.maxX else { return false }
        return !frame.intersects(toggle.insetBy(dx: 1, dy: 1))
    }

    /// The bubble's top-left corner: under the toggle, centered on it,
    /// kept inside the display.
    static func bubbleOrigin(size: CGSize, under toggle: CGRect, display: CGRect,
                             gap: CGFloat = 40) -> CGPoint {
        let inset: CGFloat = 8
        let x = min(max(toggle.midX - size.width / 2, display.minX + inset),
                    display.maxX - size.width - inset)
        let y = min(toggle.maxY + gap, display.maxY - size.height - inset)
        return CGPoint(x: x, y: y)
    }
}
