// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit

/// Control Center's app list, behind System Settings › Menu Bar's « Allow
/// in the Menu Bar » switches. macOS guards it like any other app's data: it
/// opens only once the person picks the file in an open panel, and that
/// choice is kept as a bookmark. Reads and writes go through the preferences
/// daemon, as System Settings' own do, so Control Center sees each change at
/// once (measured on macOS 27.0: an icon goes and comes back in place).
enum ForkMenuCurtainAppList {
    static var fileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist")
    }

    private static let key = "trackedApplications" as CFString

    /// Whether the list can be read now.
    static var hasAccess: Bool { read() != nil }

    /// Asks the person to pick the file, and keeps the choice. True when the
    /// list can then be read.
    @discardableResult
    static func requestAccess(message: String, prompt: String) -> Bool {
        let panel = NSOpenPanel()
        panel.message = message
        panel.prompt = prompt
        panel.directoryURL = fileURL.deletingLastPathComponent()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url,
              url.standardizedFileURL.path == fileURL.standardizedFileURL.path else { return false }
        if let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil,
                                                relativeTo: nil) {
            UserDefaults.standard.set(bookmark, forKey: ForkDefaultsKey.menuCurtainAppListBookmark)
        }
        return withAccess(url) { readList() != nil } ?? false
    }

    /// The list, or nil without access.
    static func read() -> [Any]? {
        withAccess { readList() }
    }

    /// Sets these apps' switches; returns the apps actually changed, or nil
    /// when the list could not be read or written.
    static func setAllowed(_ allowed: Bool, for bundles: Set<String>) -> Set<String>? {
        guard !bundles.isEmpty else { return [] }
        return withAccess {
            guard let list = readList() else { return nil }
            let result = ForkMenuCurtainTrackedList.setting(allowed, for: bundles, in: list)
            guard !result.changed.isEmpty else { return [] }
            guard let data = ForkMenuCurtainTrackedList.encode(result.list) else { return nil }
            CFPreferencesSetValue(key, data as CFData, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
            guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else { return nil }
            return result.changed
        }
    }

    private static var domain: CFString { fileURL.deletingPathExtension().path as CFString }

    private static func readList() -> [Any]? {
        CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        if let data = CFPreferencesCopyValue(key, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? Data,
           let list = ForkMenuCurtainTrackedList.decode(data) {
            return list
        }
        guard let data = try? Data(contentsOf: fileURL),
              let outer = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let inner = outer["trackedApplications"] as? Data else { return nil }
        return ForkMenuCurtainTrackedList.decode(inner)
    }

    /// Runs `body` inside the kept bookmark's access, if there is one.
    private static func withAccess<T>(_ body: () -> T?) -> T? {
        var stale = false
        guard let bookmark = UserDefaults.standard.data(forKey: ForkDefaultsKey.menuCurtainAppListBookmark),
              let url = try? URL(resolvingBookmarkData: bookmark, options: .withSecurityScope, relativeTo: nil,
                                 bookmarkDataIsStale: &stale) else { return body() }
        return withAccess(url, body)
    }

    private static func withAccess<T>(_ url: URL, _ body: () -> T?) -> T? {
        let started = url.startAccessingSecurityScopedResource()
        defer { if started { url.stopAccessingSecurityScopedResource() } }
        return body()
    }
}
