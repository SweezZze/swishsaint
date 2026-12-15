// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import SwiftUI

/// While an icon of the menu bar is held with ⌘ (macOS's way to move it),
/// Curtain's two zones light up: orange on its left, where an icon gets
/// hidden, green on its right, where it always stays. They go out when the
/// icon is let go.
///
/// A listen-only session tap sees the press and the release (it never holds
/// an event back) and hands them to the main thread; the zones are drawn in a
/// window every click goes through.
final class ForkMenuCurtainDragHint {
    static let shared = ForkMenuCurtainDragHint()

    private let lock = NSLock()
    private var port: CFMachPort?
    private var source: CFRunLoopSource?

    // Main thread only.
    private var geometry: ForkMenuCurtainTour.Geometry?
    private var panel: NSPanel?
    private var host: NSHostingView<ForkMenuCurtainZoneMarks>?
    /// The icons last read and where Curtain's icon was then: shown at once
    /// at the next press, slid along with the row, while fresh reads come.
    private var items: [ForkMenuCurtainItem] = []
    private var readToggle: CGRect?
    private var lastRead = 0.0
    private var timer: Timer?
    private var pressed = false
    private var generation = 0

    private init() {}

    /// Main thread: `geometry` gives Curtain's icon and display.
    func start(geometry: @escaping ForkMenuCurtainTour.Geometry) {
        self.geometry = geometry
        guard lock.withLock({ port }) == nil else { return }
        let mask = CGEventMask(1 << CGEventType.leftMouseDown.rawValue)
            | CGEventMask(1 << CGEventType.leftMouseUp.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, _ in
                let hint = ForkMenuCurtainDragHint.shared
                switch type {
                case .leftMouseDown where event.flags.contains(.maskCommand):
                    let point = event.location
                    DispatchQueue.main.async { hint.press(at: point) }
                case .leftMouseUp:
                    DispatchQueue.main.async { hint.release() }
                case .tapDisabledByTimeout, .tapDisabledByUserInput:
                    if let port = hint.lock.withLock({ hint.port }) { CGEvent.tapEnable(tap: port, enable: true) }
                default:
                    break
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: nil
        ) else { return }
        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        lock.withLock {
            port = tap
            source = runLoopSource
        }
        if let runLoopSource { PointerTapRunLoop.add(runLoopSource) }
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    /// Main thread: nothing of it stays, not even the zones on screen.
    func stop() {
        let (tap, runLoopSource) = lock.withLock { () -> (CFMachPort?, CFRunLoopSource?) in
            defer {
                port = nil
                source = nil
            }
            return (port, source)
        }
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let runLoopSource { PointerTapRunLoop.remove(runLoopSource, invalidating: tap) }
        geometry = nil
        pressed = false
        items = []
        readToggle = nil
        timer?.invalidate()
        timer = nil
        hide()
    }

    // MARK: Main thread

    private func press(at point: CGPoint) {
        guard let place = geometry?(),
              ForkMenuCurtainTourLayout.isOnMenuBar(point, toggle: place.toggle, display: place.display)
        else { return }
        pressed = true
        generation += 1
        redraw()
        read()
        // macOS slides the whole row, Curtain's icon with it, to make room
        // for the icon held: the zones follow it while the press lasts.
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            guard let self, self.pressed else { return }
            // A release the tap missed (it was paused): the button says so.
            guard NSEvent.pressedMouseButtons & 1 != 0 else {
                self.release()
                return
            }
            self.redraw()
            if ProcessInfo.processInfo.systemUptime - self.lastRead > 0.5 { self.read() }
        }
    }

    private func release() {
        guard pressed else { return }
        pressed = false
        generation += 1
        timer?.invalidate()
        timer = nil
        // The icon lands a moment after the release: the zones stay that long.
        let current = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self, self.generation == current, !self.pressed else { return }
            self.hide()
        }
    }

    /// Reads the icons around Curtain's, off the main thread.
    private func read() {
        lastRead = ProcessInfo.processInfo.systemUptime
        guard AXIsProcessTrusted() else { return }
        let current = generation
        ForkMenuCurtainInventory.snapshot { [weak self] snapshot in
            guard let self, self.pressed, self.generation == current, let place = self.geometry?() else { return }
            self.items = snapshot.items
            self.readToggle = place.toggle
            self.redraw()
        }
    }

    private func redraw() {
        guard let place = geometry?() else { return }
        let items = readToggle.map { ForkMenuCurtainTourLayout.following(self.items, readWith: $0, now: place.toggle) }
            ?? []
        let zones = ForkMenuCurtainTourLayout.zones(items: items, toggle: place.toggle, display: place.display)
        let locked = ForkMenuCurtainTourLayout.locked(items: items, toggle: place.toggle, display: place.display)
        show(zones, locked: locked, place: place)
    }

    private func show(_ zones: (hidden: CGRect, visible: CGRect), locked: [CGRect],
                      place: (toggle: CGRect, display: CGRect)) {
        let text = ForkMenuCurtainStrings.strings(L10n.shared.language)
        let local = { (rect: CGRect) in rect.offsetBy(dx: -place.display.minX, dy: -place.display.minY) }
        let marks = ForkMenuCurtainZoneMarks(hidden: local(zones.hidden), visible: local(zones.visible),
                                             locked: locked.map(local), toggle: local(place.toggle),
                                             closed: ForkMenuCurtain.isClosed, text: text)
        let frame = ForkMenuCurtainTour.cocoa(place.display)
        if let panel, let host {
            host.rootView = marks
            panel.setFrame(frame, display: true)
            return
        }
        let panel = ForkMenuCurtainTour.clickThroughPanel(frame: frame)
        let host = NSHostingView(rootView: marks)
        host.sizingOptions = []
        host.frame = CGRect(origin: .zero, size: frame.size)
        host.autoresizingMask = [.width, .height]
        panel.contentView = host
        ForkMenuCurtainTour.fadeIn(panel)
        self.panel = panel
        self.host = host
    }

    private func hide() {
        if let panel { ForkMenuCurtainTour.fadeOut(panel) }
        panel = nil
        host = nil
    }
}
