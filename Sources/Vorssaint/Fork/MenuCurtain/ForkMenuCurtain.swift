// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import Combine
import SwiftUI

/// Curtain's icon in the menu bar and what it hides. Its icon is the
/// boundary: the apps whose icons sit on its left are switched off in System
/// Settings › Menu Bar while the curtain is closed (`ForkMenuCurtainAppList`),
/// and switched back on when it opens, when the app quits, and at the next
/// launch after a crash (the journal). macOS's own items stay. Every entry
/// point checks the feature, Accessibility and the list's access; switching
/// it off gives every icon back and stops every timer, monitor and observer.
/// Main thread only.
final class ForkMenuCurtain: NSObject {
    static let shared = ForkMenuCurtain()

    static let autosaveName = "fork.menuCurtain.toggle"

    /// The per-app switches came with macOS 26.
    static var isSupported: Bool {
        if #available(macOS 26, *) { return true }
        return false
    }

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
    /// What the person asked for.
    private var wantsHidden = false
    /// Bumped by every change of intent: work started for an older one is dropped.
    private var generation = 0
    private var settings = Settings()
    private var rehideTimer: Timer?
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    private var accessibilityObserver: AnyCancellable?
    private var popover: NSPopover?
    /// The relaunch window was just shown: it said what to do, no bubble on top.
    private var relaunchOffered = false

    private var text: ForkMenuCurtainStrings { ForkMenuCurtainStrings.strings(L10n.shared.language) }
    private var ownBundle: String? { Bundle.main.bundleIdentifier }

    private var sides: [String: Bool] {
        get { ForkMenuCurtainLayout.decodeSides(UserDefaults.standard.string(forKey: ForkDefaultsKey.menuCurtainSections)) }
        set { UserDefaults.standard.set(ForkMenuCurtainLayout.encodeSides(newValue), forKey: ForkDefaultsKey.menuCurtainSections) }
    }

    /// The apps Curtain switched off, kept across a crash.
    private var switchedOff: Set<String> {
        get { ForkMenuCurtainTrackedList.decodeJournal(UserDefaults.standard.string(forKey: ForkDefaultsKey.menuCurtainSwitchedOff)) }
        set { UserDefaults.standard.set(ForkMenuCurtainTrackedList.encodeJournal(newValue), forKey: ForkDefaultsKey.menuCurtainSwitchedOff) }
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
        let hideAtLaunch = atLaunch && UserDefaults.standard.bool(forKey: ForkDefaultsKey.menuCurtainHideAtLaunch)
        if !switchedOff.isEmpty {
            // Left switched off by a crash: kept hidden if asked, given back otherwise.
            if hideAtLaunch {
                wantsHidden = true
                updateIcon()
            } else {
                restore()
            }
        }
        if hideAtLaunch {
            // Leaves macOS time to place this icon and the other apps theirs.
            let current = generation
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                guard let self, self.item != nil, self.generation == current else { return }
                self.setHidden(true, byPerson: false)
            }
        } else if !atLaunch && ForkMenuCurtainAppList.access() != .full {
            // Just switched on without the list: ask now, not at the first click.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self, self.item != nil, ForkMenuCurtainAppList.access() != .full else { return }
                self.relaunchOffered = false
                if !self.askAccess() {
                    if !self.relaunchOffered { self.explain(self.text.needsWrite) }
                } else if !UserDefaults.standard.bool(forKey: ForkDefaultsKey.menuCurtainHintShown),
                          self.startTour() {
                    UserDefaults.standard.set(true, forKey: ForkDefaultsKey.menuCurtainHintShown)
                }
            }
        } else if !UserDefaults.standard.bool(forKey: ForkDefaultsKey.menuCurtainHintShown) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                // Only once it shows: an icon with no place yet gets it at the next launch.
                guard let self, self.item != nil, self.startTour() else { return }
                UserDefaults.standard.set(true, forKey: ForkDefaultsKey.menuCurtainHintShown)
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
        // Quitting gives every icon back: nothing stays switched off behind the person.
        observe(NotificationCenter.default, NSApplication.willTerminateNotification) { [weak self] _ in
            self?.restore()
        }
        accessibilityObserver = Permissions.shared.$accessibility
            .removeDuplicates()
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] granted in
                if !granted { self?.setHidden(false, byPerson: false) }
            }
        // Clicks are only watched while « click on an empty spot » is on.
        if settings.emptyClick { ForkMenuCurtainClickTap.start() }
        ForkMenuCurtainDragHint.shared.start(geometry: tourGeometry())
    }

    private func uninstall() {
        generation += 1
        wantsHidden = false
        restore()
        rehideTimer?.invalidate()
        rehideTimer = nil
        ForkMenuCurtainClickTap.stop()
        for (center, token) in observers { center.removeObserver(token) }
        observers = []
        accessibilityObserver = nil
        popover?.close()
        popover = nil
        ForkMenuCurtainTour.shared.close()
        ForkMenuCurtainDragHint.shared.stop()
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
        if current.emptyClick != settings.emptyClick {
            if current.emptyClick { ForkMenuCurtainClickTap.start() } else { ForkMenuCurtainClickTap.stop() }
        }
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

    /// The guided tour, from the settings page: only while the icon is there.
    static func showTour() {
        shared.startTour()
    }

    static var canShowTour: Bool { shared.item != nil }

    /// Closed: the icons on its left are hidden, and a new one dragged there
    /// waits for the next time it is opened.
    static var isClosed: Bool { shared.item != nil && shared.wantsHidden }

    @discardableResult
    private func startTour() -> Bool {
        guard item != nil else { return false }
        popover?.close()
        return ForkMenuCurtainTour.shared.start(geometry: tourGeometry())
    }

    /// The icon and its display as the tour and the zones read them.
    private func tourGeometry() -> ForkMenuCurtainTour.Geometry {
        { [weak self] () -> (toggle: CGRect, display: CGRect)? in
            guard let place = self?.toggleGeometry() else { return nil }
            return (toggle: place.frame, display: place.display)
        }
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
        if byPerson { ForkMenuCurtainTour.shared.toggled(hidden: hidden) }
        if hidden {
            hide(explaining: byPerson)
        } else {
            restore()
            if byPerson { scheduleRehide() }
        }
    }

    /// Reads where the icons are, then switches off the apps on the left.
    private func hide(explaining: Bool) {
        guard AXIsProcessTrusted() else {
            fail(explaining ? text.needsAccessibility : nil)
            return
        }
        // A click on the icon without the list asks for it right away. The
        // write itself is tried below: a list that reads may still refuse it.
        relaunchOffered = false
        guard ForkMenuCurtainAppList.read() != nil || (explaining && askAccess()) else {
            fail(explaining && !relaunchOffered ? text.needsAccess : nil)
            return
        }
        guard let geometry = toggleGeometry() else {
            fail(nil)
            return
        }
        let current = generation
        let own = ownBundle
        ForkMenuCurtainInventory.snapshot { [weak self] snapshot in
            guard let self, self.generation == current, self.wantsHidden, self.item != nil else { return }
            // Apps already switched off are not in the read: they keep their side.
            let read = ForkMenuCurtainLayout.sides(of: snapshot.items, toggle: geometry.frame,
                                                   display: geometry.display, own: own)
            let sides = ForkMenuCurtainLayout.remembering(read, over: self.sides)
            self.sides = sides
            guard let list = ForkMenuCurtainAppList.read() else {
                self.fail(explaining ? self.text.needsAccess : nil)
                return
            }
            let switches = ForkMenuCurtainTrackedList.switches(list)
            let owners = ForkMenuCurtainTrackedList.owners(list)
            let ownTracked = own.flatMap { ForkMenuCurtainTrackedList.trackedID(for: $0, among: Set(switches.keys)) }
            // Only apps whose switch is on: one the person turned off stays theirs.
            let wanted = Set(ForkMenuCurtainLayout.toHide(sides: sides, own: own).compactMap {
                self.trackedID(for: $0, among: switches, owners: owners)
            }).subtracting(ownTracked.map { [$0] } ?? []).filter { switches[$0] == true }
            // This app's own icon has no switch of its own to use (Curtain's
            // icon would go with it): it steps aside by itself.
            let ownHidden = self.hideOwnIcon(left: geometry.frame, display: geometry.display)
            guard !wanted.isEmpty || !self.switchedOff.isEmpty || ownHidden else {
                // Nothing placed on the left yet: say how, rather than look broken.
                self.fail(explaining ? self.text.firstHint : nil)
                return
            }
            // Refused although the list reads: ask for the file, then try once more.
            guard let changed = ForkMenuCurtainAppList.setAllowed(false, for: wanted)
                    ?? (explaining && self.askAccess() ? ForkMenuCurtainAppList.setAllowed(false, for: wanted) : nil)
            else {
                self.fail(explaining && !self.relaunchOffered ? self.text.needsWrite : nil)
                return
            }
            self.switchedOff.formUnion(changed)
        }
    }

    /// The open panel for Control Center's app list. True once changes go
    /// through; when macOS waits for a relaunch, offers it.
    private func askAccess() -> Bool {
        switch ForkMenuCurtainAppList.requestAccess(message: text.panelMessage, prompt: text.panelPrompt) {
        case .granted:
            return true
        case .needsRelaunch:
            relaunchOffered = true
            Self.offerRelaunch(text)
            return false
        case .cancelled:
            return false
        }
    }

    /// macOS applies the picked file at the next launch only: says so, and relaunches if asked.
    static func offerRelaunch(_ text: ForkMenuCurtainStrings) {
        let alert = NSAlert()
        alert.messageText = text.relaunchTitle
        alert.informativeText = text.relaunchBody
        alert.addButton(withTitle: text.relaunchNow)
        alert.addButton(withTitle: text.relaunchLater)
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            appDelegate()?.relaunchApp()
        }
    }

    /// Switches back on every app Curtain switched off.
    private func restore() {
        showOwnIcon()
        let journal = switchedOff
        guard !journal.isEmpty, ForkMenuCurtainAppList.setAllowed(true, for: journal) != nil else { return }
        switchedOff = []
    }

    private func fail(_ message: String?) {
        wantsHidden = false
        showOwnIcon()
        updateIcon()
        if ForkMenuCurtainTour.shared.isActive {
            // The tour's bubble says it, in place of a note on top of it, and
            // goes back to « try to hide » even when there is nothing to say.
            ForkMenuCurtainTour.shared.failed(message.map { $0 == text.firstHint ? text.tourNothingYet : $0 })
        } else if let message {
            explain(message)
        }
    }

    /// The list's name for a running bundle: itself, the app it lives in by
    /// name (`com.macpaw.CleanMyMac4.Menu`), or the app around its bundle.
    private func trackedID(for bundle: String, among switches: [String: Bool],
                           owners: (bundles: [String: String], paths: [String: String])) -> String? {
        let tracked = Set(switches.keys)
        if tracked.contains(bundle) { return bundle }
        if let owner = owners.bundles[bundle], tracked.contains(owner) { return owner }
        if let id = ForkMenuCurtainTrackedList.trackedID(for: bundle, among: tracked) { return id }
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first else { return nil }
        if let path = app.executableURL?.standardizedFileURL.path, let owner = owners.paths[path],
           tracked.contains(owner) {
            return owner
        }
        guard var url = app.bundleURL else { return nil }
        while url.pathComponents.count > 1 {
            url.deleteLastPathComponent()
            if url.pathExtension == "app", let id = Bundle(url: url)?.bundleIdentifier, tracked.contains(id) {
                return id
            }
        }
        return nil
    }

    // MARK: This app's own icon

    /// Set while this app's main icon is hidden by Curtain.
    private var ownIconHidden = false
    private var ownIconObservation: NSKeyValueObservation?
    private weak var ownIconItem: NSStatusItem?

    private static var ownMainItem: NSStatusItem? { appDelegate()?.forkStatusController?.statusItem }

    /// This app's main icon, top-left origin, while it shows.
    static func ownMainIconFrame() -> CGRect? {
        guard let item = ownMainItem, item.isVisible, let window = item.button?.window,
              let primary = NSScreen.screens.first else { return nil }
        return ForkMenuCurtainLayout.topLeft(window.frame, primaryHeight: primary.frame.height)
    }

    /// Hides this app's main icon when it sits left of Curtain's.
    private func hideOwnIcon(left toggle: CGRect, display: CGRect) -> Bool {
        if ownIconHidden {
            // Still the same icon, still aside. The app makes a new one when
            // the person opens it to find its icon: that one is left to show.
            if let item = ownIconItem, item === Self.ownMainItem, !item.isVisible { return true }
            ownIconHidden = false
            ownIconObservation = nil
        }
        guard let item = Self.ownMainItem, let frame = Self.ownMainIconFrame(),
              ForkMenuCurtainLayout.isOwnIconOnLeft(frame, toggle: toggle, display: display) else { return false }
        ownIconHidden = true
        ownIconItem = item
        item.isVisible = false
        // The app shows it again on some changes of its own: put back aside.
        ownIconObservation = item.observe(\.isVisible, options: [.new]) { [weak self] item, _ in
            guard item.isVisible else { return }
            // At once on the main thread, so the row does not jump for a moment.
            let putAside = {
                guard let self, self.ownIconHidden, self.ownIconItem === item else { return }
                item.isVisible = false
            }
            if Thread.isMainThread { putAside() } else { DispatchQueue.main.async(execute: putAside) }
        }
        return true
    }

    private func showOwnIcon() {
        guard ownIconHidden else { return }
        ownIconHidden = false
        ownIconObservation = nil
        ownIconItem = nil
        guard let controller = appDelegate()?.forkStatusController else { return }
        controller.statusItem?.isVisible = !controller.mainItemHiddenByChoice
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

    /// From `ForkMenuCurtainClickTap`, on the main thread.
    static func clicked(at point: CGPoint) {
        shared.clickedElsewhere(at: point)
    }

    /// A click on an empty spot of the menu bar, if asked: shows or hides
    /// like a click on Curtain's icon. A click on an icon (this one included)
    /// or a menu is not an empty spot.
    private func clickedElsewhere(at point: CGPoint) {
        guard item != nil, settings.emptyClick, AXIsProcessTrusted(),
              let (display, barHeight) = ForkMenuCurtainScreen.display(containing: point),
              ForkMenuCurtainLayout.isInMenuBar(point, display: display, barHeight: barHeight) else { return }
        let current = generation
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let role = ForkMenuCurtainInventory.role(at: point)
            DispatchQueue.main.async {
                guard let self, self.item != nil, self.generation == current else { return }
                if ForkMenuCurtainLayout.isEmptySpot(role: role) {
                    self.setHidden(!self.wantsHidden, byPerson: true)
                } else if role == nil, NSApp.isActive, !self.ownIconContains(point) {
                    self.toggleUnlessMenuOpens(after: current)
                }
            }
        }
    }

    /// While this app is in front the bar is its own, and Accessibility
    /// does not answer a process about itself: the click is on one of its
    /// menus if a menu opens, on an empty spot otherwise.
    private func toggleUnlessMenuOpens(after current: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            guard let self, self.item != nil, self.generation == current, !ForkMenuCurtainScreen.menuIsOpen()
            else { return }
            self.setHidden(!self.wantsHidden, byPerson: true)
        }
    }

    /// Whether a point (top-left origin) is on one of this app's menu bar icons.
    private func ownIconContains(_ point: CGPoint) -> Bool {
        guard let primary = NSScreen.screens.first else { return true }
        let flipped = CGPoint(x: point.x, y: primary.frame.maxY - point.y)
        return NSApp.windows.contains { window in
            window.isVisible && window.level == .statusBar && window.frame.contains(flipped)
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
