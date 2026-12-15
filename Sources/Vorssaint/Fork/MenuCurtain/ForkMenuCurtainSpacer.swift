// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit

/// An invisible item just left of Curtain's icon. Closed, it widens at once
/// and pushes every icon on its left out of the screen, macOS's own included
/// (Bluetooth, Wi-Fi, sound…), which have no switch to turn off. Open, it
/// takes no room.
final class ForkMenuCurtainSpacer {
    static let autosaveName = "fork.menuCurtain.spacer"
    private static let positionPrefix = "NSStatusItem Preferred Position "
    private static let expandedLength: CGFloat = 10_000

    private var item: NSStatusItem?

    /// Widens it, after putting it back next to Curtain's icon if the person
    /// moved that one since.
    /// Widened only once seen right before Curtain's icon: anywhere else it
    /// would push that icon away too. `still` says whether it is still wanted.
    func expand(nextTo toggle: NSStatusItem, still: @escaping () -> Bool) {
        if item != nil, isNext(to: toggle) {
            item?.length = Self.expandedLength
            return
        }
        place(nextTo: toggle)
        // macOS lays the new item out a moment later.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self, weak toggle] in
            guard let self, let toggle, still() else { return }
            if self.isNext(to: toggle) {
                self.item?.length = Self.expandedLength
            } else {
                NSLog("[Curtain] spacer not next to the icon: %@ vs %@",
                      NSStringFromRect(self.frame ?? .zero), NSStringFromRect(toggle.button?.window?.frame ?? .zero))
            }
        }
    }

    func collapse() {
        item?.length = 0
    }

    func remove() {
        if let item { NSStatusBar.system.removeStatusItem(item) }
        item = nil
    }

    /// macOS orders the items by the position saved under their name: a
    /// position a little further left than Curtain's icon puts this one right
    /// before it.
    private func place(nextTo toggle: NSStatusItem) {
        remove()
        guard let window = toggle.button?.window, let screen = window.screen ?? NSScreen.main else { return }
        let defaults = UserDefaults.standard
        let saved = (defaults.object(forKey: Self.positionPrefix + ForkMenuCurtain.autosaveName) as? NSNumber)?.doubleValue
        let right = saved ?? Double(screen.frame.maxX - window.frame.maxX)
        defaults.set(right + Double(window.frame.width) / 2, forKey: Self.positionPrefix + Self.autosaveName)
        let item = NSStatusBar.system.statusItem(withLength: 0)
        item.autosaveName = Self.autosaveName
        item.behavior = []
        item.isVisible = true
        self.item = item
    }

    private func isNext(to toggle: NSStatusItem) -> Bool {
        guard let mine = item?.button?.window?.frame, let theirs = toggle.button?.window?.frame else { return false }
        return abs(mine.maxX - theirs.minX) <= 2 && abs(mine.midY - theirs.midY) <= 4
    }

    /// Where it is, for checks.
    var frame: CGRect? { item?.button?.window?.frame }
}
