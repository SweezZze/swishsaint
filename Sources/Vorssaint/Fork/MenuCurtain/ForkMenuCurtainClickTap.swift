// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit

/// Watches left clicks anywhere, for « a click on an empty spot of the menu
/// bar ». An app's own event monitors miss a click on the menu bar while that
/// app is in front (a Settings window open): a listen-only session tap sees
/// them all and never holds an event back. It runs on the shared pointer
/// thread and only hands the click's position to the main thread.
enum ForkMenuCurtainClickTap {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var port: CFMachPort?
    nonisolated(unsafe) private static var source: CFRunLoopSource?

    /// Main thread. Each left click's position (top-left origin) goes to
    /// `ForkMenuCurtain.clicked(at:)` on the main thread.
    static func start() {
        guard lock.withLock({ port }) == nil else { return }
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .tailAppendEventTap,
            options: .listenOnly,
            eventsOfInterest: CGEventMask(1 << CGEventType.leftMouseDown.rawValue),
            callback: { _, type, event, _ in
                switch type {
                case .leftMouseDown:
                    let point = event.location
                    DispatchQueue.main.async { ForkMenuCurtain.clicked(at: point) }
                case .tapDisabledByTimeout, .tapDisabledByUserInput:
                    if let port = ForkMenuCurtainClickTap.lock.withLock({ ForkMenuCurtainClickTap.port }) {
                        CGEvent.tapEnable(tap: port, enable: true)
                    }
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

    /// Main thread. Clicks already on their way still arrive; Curtain drops
    /// them once its icon is gone.
    static func stop() {
        let (tap, runLoopSource) = lock.withLock { () -> (CFMachPort?, CFRunLoopSource?) in
            defer { port = nil; source = nil }
            return (port, source)
        }
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let runLoopSource { PointerTapRunLoop.remove(runLoopSource, invalidating: tap) }
    }
}
