// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit
import ApplicationServices

/// Where the other apps' menu bar icons are, read over Accessibility (each
/// app's extras menu bar), and the clock's frame. Geometry only: never reads
/// titles nor presses anything. Positions are right only while nothing is
/// hidden, so Curtain reads them just before it hides.
enum ForkMenuCurtainInventory {
    struct Snapshot {
        var items: [ForkMenuCurtainItem] = []
        /// macOS's clock, which the allow-list stops from opening
        /// Notification Center: Curtain replays a click on it.
        var clock: CGRect?
    }

    private static let shortTimeout: Float = 0.1
    private static let longTimeout: Float = 0.5
    private static let clockIdentifier = "com.apple.menuextra.clock"

    private typealias App = (pid: pid_t, bundleID: String)

    /// The running apps that may own menu bar icons: apps and helpers, not
    /// the XPC services and extensions (dozens, each would sit out the timeout).
    static func runningBundles(excluding own: pid_t = getpid()) -> [(pid: pid_t, bundleID: String)] {
        NSWorkspace.shared.runningApplications.compactMap { app in
            guard app.processIdentifier != own, let bundle = app.bundleIdentifier,
                  !["xpc", "appex"].contains(app.bundleURL?.pathExtension ?? "") else { return nil }
            return (app.processIdentifier, bundle)
        }
    }

    /// Reads every app at once, off the main thread; `completion` runs on the main queue.
    static func snapshot(completion: @escaping (Snapshot) -> Void) {
        let apps: [App] = runningBundles().map { ($0.pid, $0.bundleID) }
        DispatchQueue.global(qos: .userInitiated).async {
            var reads = [[ForkMenuCurtainItem]?](repeating: [], count: apps.count)
            let lock = NSLock()
            DispatchQueue.concurrentPerform(iterations: apps.count) { index in
                let read = items(of: apps[index], timeout: shortTimeout)
                lock.lock(); reads[index] = read; lock.unlock()
            }
            // A busy app gets one more, longer try; one that never answers is
            // left out, and keeps the side it was last seen on.
            for index in reads.indices where reads[index] == nil {
                reads[index] = items(of: apps[index], timeout: longTimeout)
            }
            var snapshot = Snapshot(items: reads.compactMap { $0 }.flatMap { $0 })
            snapshot.clock = clockFrame()
            DispatchQueue.main.async { completion(snapshot) }
        }
    }

    /// The clock's frame, read off the main thread.
    static func clockFrame() -> CGRect? {
        for agent in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.MenuBarAgent") {
            let app = AXUIElementCreateApplication(agent.processIdentifier)
            AXUIElementSetMessagingTimeout(app, longTimeout)
            for child in extras(app) ?? [] where string(child, kAXIdentifierAttribute) == clockIdentifier {
                return frame(child)
            }
        }
        return nil
    }

    /// The role at a point of the screen (top-left origin), to tell an empty
    /// spot of the menu bar from a menu or an icon. Off the main thread.
    static func role(at point: CGPoint) -> String? {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, shortTimeout)
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit) == .success,
              let hit else { return nil }
        AXUIElementSetMessagingTimeout(hit, shortTimeout)
        return string(hit, kAXRoleAttribute)
    }

    /// Whether the clock is under a point (top-left origin). Off the main thread.
    static func isClock(at point: CGPoint) -> Bool {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, shortTimeout)
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &hit) == .success,
              let hit else { return false }
        AXUIElementSetMessagingTimeout(hit, shortTimeout)
        return string(hit, kAXIdentifierAttribute) == clockIdentifier
    }

    /// nil when the app did not answer in time.
    private static func items(of app: App, timeout: Float) -> [ForkMenuCurtainItem]? {
        let element = AXUIElementCreateApplication(app.pid)
        AXUIElementSetMessagingTimeout(element, timeout)
        var bar: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, kAXExtrasMenuBarAttribute as CFString, &bar)
        switch status {
        case .success: break
        case .cannotComplete: return nil
        default: return []
        }
        guard let bar, CFGetTypeID(bar) == AXUIElementGetTypeID() else { return [] }
        let barElement = unsafeBitCast(bar, to: AXUIElement.self)
        AXUIElementSetMessagingTimeout(barElement, timeout)
        return (children(barElement) ?? []).compactMap { child in
            AXUIElementSetMessagingTimeout(child, timeout)
            return frame(child).map { ForkMenuCurtainItem(bundleID: app.bundleID, frame: $0) }
        }
    }

    private static func extras(_ app: AXUIElement) -> [AXUIElement]? {
        var bar: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXExtrasMenuBarAttribute as CFString, &bar) == .success,
              let bar, CFGetTypeID(bar) == AXUIElementGetTypeID() else { return nil }
        return children(unsafeBitCast(bar, to: AXUIElement.self))
    }

    private static func children(_ element: AXUIElement) -> [AXUIElement]? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value) == .success else {
            return nil
        }
        return value as? [AXUIElement]
    }

    private static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }

    private static func frame(_ element: AXUIElement) -> CGRect? {
        var position: CFTypeRef?, size: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &position) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &size) == .success,
              let position, let size,
              CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero, extent = CGSize.zero
        guard AXValueGetValue(unsafeBitCast(position, to: AXValue.self), .cgPoint, &point),
              AXValueGetValue(unsafeBitCast(size, to: AXValue.self), .cgSize, &extent),
              extent.width > 0, extent.height > 0 else { return nil }
        return CGRect(origin: point, size: extent)
    }
}
