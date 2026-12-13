// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import Combine
import SwiftUI

/// Curtain's icon in the menu bar and what it hides. Its icon is the
/// boundary: the apps whose icons sit on its left lose them while the curtain
/// is closed (`ForkMenuCurtainVisibility`), macOS's own items stay. Every
/// entry point checks the feature, macOS 27 and Accessibility; switching it
/// off gives every icon back and stops every timer, monitor and observer.
/// Main thread only.
final class ForkMenuCurtain: NSObject {
    static let shared = ForkMenuCurtain()

    static let autosaveName = "fork.menuCurtain.toggle"

    /// Whether this macOS has the allow-list Curtain hides with.
    static var isSupported: Bool { ForkMenuCurtainVisibility.isAvailable }

    /// At launch (`ForkBootstrap`): hides at once if the person asked for it.
    static func start() {
        shared.sync(atLaunch: true)
    }

    /// The Extras switch and settings imports.
    static func sync() {
        shared.sync(atLaunch: false)
    }

    private struct Settings: Equatable {
        var icon = ForkMenuCurtainIcon.fallback
        var rehideSeconds = ForkMenuCurtainRehide.fallback
        var emptyClick = false

        static var current: Settings {
            let defaults = UserDefaults.standard
            return Settings(icon: ForkMenuCurtainIcon(stored: defaults.string(forKey: ForkDefaultsKey.menuCurtainIcon) ?? ""),
                            rehideSeconds: ForkMenuCurtainRehide.sanitized(
                                defaults.integer(forKey: ForkDefaultsKey.menuCurtainRehideSeconds)),
                            emptyClick: defaults.bool(forKey: ForkDefaultsKey.menuCurtainEmptyClick))
        }
    }

    private var item: NSStatusItem?
    /// The allow-list macOS holds while icons are hidden.
    private var assertion: AnyObject?
    /// What the person asked for; the list may wait (a camera in use, a read).
    private var wantsHidden = false
    /// Bumped by every change of intent: work started for an older one is dropped.
    private var generation = 0
    private var settings = Settings()
    private var clock: CGRect?
    /// The list macOS holds now, so a launch that changes nothing asks nothing.
    private var allowedNow: [String]?
    private var replayingClock = false
    private var rehideTimer: Timer?
    private var clickMonitor: Any?
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var accessibilityObserver: AnyCancellable?
    private var capture: ForkMenuCurtainCapture?
    private var popover: NSPopover?

    private var text: ForkMenuCurtainStrings { ForkMenuCurtainStrings.strings(L10n.shared.language) }
    private var ownBundle: String? { Bundle.main.bundleIdentifier }

    private var sides: [String: Bool] {
        get { ForkMenuCurtainLayout.decodeSides(UserDefaults.standard.string(forKey: ForkDefaultsKey.menuCurtainSections)) }
        set { UserDefaults.standard.set(ForkMenuCurtainLayout.encodeSides(newValue), forKey: ForkDefaultsKey.menuCurtainSections) }
    }

    // MARK: On and off

    private func sync(atLaunch: Bool) {
        guard ForkFeature.menuCurtain.isEnabled, Self.isSupported else {
            uninstall()
            return
        }
        guard item == nil else {
            refreshSettings()
            return
        }
        install()
        if atLaunch && UserDefaults.standard.bool(forKey: ForkDefaultsKey.menuCurtainHideAtLaunch) {
            // Leaves macOS time to place this icon and the other apps theirs.
            let current = generation
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                guard let self, self.item != nil, self.generation == current else { return }
                self.setHidden(true, byPerson: false)
            }
        } else if !UserDefaults.standard.bool(forKey: ForkDefaultsKey.menuCurtainHintShown) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                guard let self, self.item != nil else { return }
                UserDefaults.standard.set(true, forKey: ForkDefaultsKey.menuCurtainHintShown)
                self.explain(self.text.firstHint)
            }
        }
    }

    private func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = Self.autosaveName
        item.behavior = []
        item.isVisible = true
        if let button = item.button {
            button.target = self
            button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        self.item = item
        settings = .current
        wantsHidden = false
        updateIcon()

        observe(NotificationCenter.default, UserDefaults.didChangeNotification) { [weak self] _ in
            self?.refreshSettings()
        }
        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.didLaunchApplicationNotification) { [weak self] note in
            self?.appLaunched(note)
        }
        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification) { [weak self] _ in
            self?.reapply()
        }
        accessibilityObserver = Permissions.shared.$accessibility
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] granted in
                if !granted { self?.setHidden(false, byPerson: false) }
            }
        let capture = ForkMenuCurtainCapture()
        capture.onChange = { [weak self] in self?.captureChanged() }
        self.capture = capture
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.clickedElsewhere(event)
        }
    }

    private func uninstall() {
        generation += 1
        wantsHidden = false
        lift()
        rehideTimer?.invalidate()
        rehideTimer = nil
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        clickMonitor = nil
        for (center, token) in observers { center.removeObserver(token) }
        observers = []
        accessibilityObserver = nil
        capture?.stop()
        capture = nil
        popover?.close()
        popover = nil
        clock = nil
        replayingClock = false
        if let item { NSStatusBar.system.removeStatusItem(item) }
        item = nil
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         _ block: @escaping (Notification) -> Void) {
        observers.append((center, center.addObserver(forName: name, object: nil, queue: .main, using: block)))
    }

    private func refreshSettings() {
        guard item != nil else { return }
        let current = Settings.current
        guard current != settings else { return }
        let rehideChanged = current.rehideSeconds != settings.rehideSeconds
        settings = current
        updateIcon()
        if rehideChanged, rehideTimer != nil { scheduleRehide() }
    }

    // MARK: The icon

    @objc private func clicked() {
        guard item != nil else { return }
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showMenu()
        } else {
            setHidden(!wantsHidden, byPerson: true)
        }
    }

    private func showMenu() {
        guard let button = item?.button else { return }
        let menu = NSMenu()
        let toggle = NSMenuItem(title: wantsHidden ? text.menuShow : text.menuHide,
                                action: #selector(menuToggle), keyEquivalent: "")
        toggle.target = self
        menu.addItem(toggle)
        menu.addItem(.separator())
        let settings = NSMenuItem(title: text.menuSettings, action: #selector(openSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
    }

    @objc private func menuToggle() {
        setHidden(!wantsHidden, byPerson: true)
    }

    @objc private func openSettings() {
        ForkSettingsPages.open(.menuCurtain)
        (NSApp.delegate as? AppDelegate)?.openSettingsWindow()
    }

    private func updateIcon() {
        guard let button = item?.button else { return }
        let style = settings.icon
        let image = NSImage(systemSymbolName: style.symbol(hidden: wantsHidden), accessibilityDescription: text.tooltip)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: style.pointSize, weight: .semibold))
        image?.isTemplate = true
        button.image = image
        button.toolTip = text.tooltip
    }

    /// A short note under the icon, gone at the next click.
    private func explain(_ message: String) {
        guard let button = item?.button, button.window != nil else { return }
        popover?.close()
        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView:
            Text(message)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 260, alignment: .leading)
                .padding(14))
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        self.popover = popover
    }

    // MARK: Hiding and showing

    private func setHidden(_ hidden: Bool, byPerson: Bool) {
        guard item != nil else { return }
        generation += 1
        rehideTimer?.invalidate()
        rehideTimer = nil
        wantsHidden = hidden
        updateIcon()
        if hidden {
            hide(explaining: byPerson)
        } else {
            lift()
            if byPerson { scheduleRehide() }
        }
    }

    /// Reads where the icons are (only right while nothing is hidden), then
    /// hands macOS the list of apps that keep theirs.
    private func hide(explaining: Bool) {
        guard AXIsProcessTrusted() else {
            wantsHidden = false
            updateIcon()
            if explaining { explain(text.needsAccessibility) }
            return
        }
        // While another app records, nothing is hidden; `captureChanged` hides after.
        guard capture?.isActive != true else { return }
        guard assertion == nil else {
            reapply()
            return
        }
        guard let geometry = toggleGeometry() else {
            wantsHidden = false
            updateIcon()
            return
        }
        let current = generation
        let own = ownBundle
        ForkMenuCurtainInventory.snapshot { [weak self] snapshot in
            guard let self, self.generation == current, self.wantsHidden, self.item != nil else { return }
            self.clock = snapshot.clock
            let read = ForkMenuCurtainLayout.sides(of: snapshot.items, toggle: geometry.frame,
                                                   display: geometry.display, own: own)
            let sides = ForkMenuCurtainLayout.remembering(read, over: self.sides)
            self.sides = sides
            let running = ForkMenuCurtainInventory.runningBundles().map(\.bundleID)
            guard !ForkMenuCurtainLayout.hiddenApps(running: running, sides: sides, own: own).isEmpty else {
                // Nothing placed on the left yet: say how, rather than look broken.
                self.wantsHidden = false
                self.updateIcon()
                if explaining { self.explain(self.text.firstHint) }
                return
            }
            self.activate(current)
        }
    }

    /// Hands macOS the list again from the sides already known: a new app,
    /// a wake, the end of a recording elsewhere.
    private func reapply() {
        guard item != nil, wantsHidden, capture?.isActive != true, AXIsProcessTrusted() else { return }
        activate(generation)
    }

    private func activate(_ current: Int) {
        let allowed = allowedList()
        ForkMenuCurtainVisibility.activate(systemItems: ForkMenuCurtainLayout.systemItems, bundles: allowed) { [weak self] new in
            guard let self else {
                ForkMenuCurtainVisibility.invalidate(new)
                return
            }
            guard let new else {
                if self.generation == current, self.assertion == nil {
                    self.wantsHidden = false
                    self.updateIcon()
                }
                return
            }
            guard self.generation == current, self.wantsHidden, self.item != nil,
                  self.capture?.isActive != true, !self.replayingClock else {
                ForkMenuCurtainVisibility.invalidate(new)
                return
            }
            // The new list first, then the old one goes: no flash of icons.
            let old = self.assertion
            self.assertion = new
            self.allowedNow = allowed
            ForkMenuCurtainVisibility.invalidate(old)
        }
    }

    private func lift() {
        ForkMenuCurtainVisibility.invalidate(assertion)
        assertion = nil
        allowedNow = nil
    }

    private func allowedList() -> [String] {
        let running = ForkMenuCurtainInventory.runningBundles().map(\.bundleID)
        return ForkMenuCurtainLayout.allowed(running: running, sides: sides, own: ownBundle)
    }

    /// Curtain's icon and its display, in Accessibility's coordinates.
    private func toggleGeometry() -> (frame: CGRect, display: CGRect)? {
        guard let window = item?.button?.window, let primary = NSScreen.screens.first else { return nil }
        let frame = window.frame
        let center = NSPoint(x: frame.midX, y: frame.midY)
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? window.screen else { return nil }
        let height = primary.frame.height
        return (ForkMenuCurtainLayout.topLeft(frame, primaryHeight: height),
                ForkMenuCurtainLayout.topLeft(screen.frame, primaryHeight: height))
    }

    // MARK: What happens around

    private func appLaunched(_ note: Notification) {
        guard assertion != nil,
              let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let bundle = app.bundleIdentifier, sides[bundle] != true,
              !["xpc", "appex"].contains(app.bundleURL?.pathExtension ?? "") else { return }
        // Off the list, a new app would lose its icons without being placed;
        // a launch already on it (a burst at login) asks macOS nothing.
        guard allowedList() != allowedNow else { return }
        reapply()
    }

    private func captureChanged() {
        guard item != nil, wantsHidden else { return }
        if capture?.isActive == true {
            lift()
        } else if assertion == nil {
            generation += 1
            hide(explaining: false)
        }
    }

    private func scheduleRehide() {
        rehideTimer?.invalidate()
        rehideTimer = nil
        guard item != nil, !wantsHidden, settings.rehideSeconds > 0 else { return }
        rehideTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(settings.rehideSeconds),
                                           repeats: false) { [weak self] _ in
            self?.rehideIfIdle()
        }
    }

    /// Waits while the pointer is in the menu bar or a menu or panel hangs from it.
    private func rehideIfIdle() {
        rehideTimer = nil
        guard item != nil, !wantsHidden else { return }
        if pointerIsInMenuBar() || ForkMenuCurtainScreen.menuIsOpen() {
            rehideTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in
                self?.rehideIfIdle()
            }
            return
        }
        setHidden(true, byPerson: false)
    }

    private func pointerIsInMenuBar() -> Bool {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) else { return false }
        return mouse.y >= screen.frame.maxY - ForkMenuCurtainScreen.barHeight(screen)
    }

    /// A click in another app. On the clock while hidden: macOS ignores it
    /// under the allow-list, so Curtain lifts it, replays the click and
    /// hides again. On an empty spot of the menu bar, if asked: toggles.
    private func clickedElsewhere(_ event: NSEvent) {
        guard item != nil, !replayingClock, let point = event.cgEvent?.location else { return }
        if assertion != nil, ForkMenuCurtainLayout.hits(point, clock) {
            // The frame read before hiding is only a first sort: the clock may
            // have grown, or a full screen app may be under the pointer.
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let onClock = ForkMenuCurtainInventory.isClock(at: point)
                DispatchQueue.main.async {
                    guard let self, onClock, self.item != nil, self.assertion != nil, !self.replayingClock else { return }
                    self.replayClock(at: point)
                }
            }
            return
        }
        guard settings.emptyClick, AXIsProcessTrusted(),
              let (display, barHeight) = ForkMenuCurtainScreen.display(containing: point),
              ForkMenuCurtainLayout.isInMenuBar(point, display: display, barHeight: barHeight) else { return }
        let current = generation
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let role = ForkMenuCurtainInventory.role(at: point)
            DispatchQueue.main.async {
                guard let self, self.item != nil, self.generation == current,
                      ForkMenuCurtainLayout.isEmptySpot(role: role) else { return }
                self.setHidden(!self.wantsHidden, byPerson: true)
            }
        }
    }

    private func replayClock(at point: CGPoint) {
        replayingClock = true
        lift()
        // MenuBarAgent takes the click once it has dropped the list.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            let source = CGEventSource(stateID: .hidSystemState)
            for type in [CGEventType.leftMouseDown, .leftMouseUp] {
                let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: point,
                                    mouseButton: .left)
                event?.setIntegerValueField(.mouseEventClickState, value: 1)
                event?.post(tap: .cghidEventTap)
            }
            // Notification Center stays open once it has taken the click.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                guard let self else { return }
                self.replayingClock = false
                // Whatever happened meanwhile, a curtain still meant closed closes.
                guard self.assertion == nil else { return }
                self.reapply()
            }
        }
    }
}

/// The menu bar's geometry, read from AppKit and the window list.
enum ForkMenuCurtainScreen {
    /// The menu bar's height on a display, also when it hides itself.
    static func barHeight(_ screen: NSScreen) -> CGFloat {
        let reserved = screen.frame.maxY - screen.visibleFrame.maxY
        return reserved > 0 ? reserved : max(screen.safeAreaInsets.top, NSStatusBar.system.thickness)
    }

    /// The display under a point (top-left origin), in the same coordinates.
    static func display(containing point: CGPoint) -> (frame: CGRect, barHeight: CGFloat)? {
        guard let primary = NSScreen.screens.first else { return nil }
        let height = primary.frame.height
        for screen in NSScreen.screens {
            let frame = ForkMenuCurtainLayout.topLeft(screen.frame, primaryHeight: height)
            if frame.contains(point) { return (frame, barHeight(screen)) }
        }
        return nil
    }

    /// Whether a menu or a panel hangs from the menu bar (a status item's
    /// menu, Notification Center…): hiding then would pull icons from under it.
    static func menuIsOpen() -> Bool {
        guard let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                       kCGNullWindowID) as? [[String: Any]] else { return false }
        guard let primary = NSScreen.screens.first else { return false }
        let tops = NSScreen.screens.map { primary.frame.height - $0.frame.maxY }
        let status = Int(CGWindowLevelForKey(.statusWindow))
        let popUp = Int(CGWindowLevelForKey(.popUpMenuWindow))
        return windows.contains { window in
            guard let layer = window[kCGWindowLayer as String] as? Int,
                  let bounds = window[kCGWindowBounds as String] as? [String: CGFloat],
                  let y = bounds["Y"], let height = bounds["Height"] else { return false }
            return ForkMenuCurtainLayout.hangsFromMenuBar(layer: layer, top: y, height: height,
                                                          statusLevel: status, popUpLevel: popUp, displayTops: tops)
        }
    }
}
