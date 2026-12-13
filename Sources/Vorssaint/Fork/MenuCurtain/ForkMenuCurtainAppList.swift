// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Sweeze

import AppKit

/// Control Center's app list, behind System Settings › Menu Bar's « Allow
/// in the Menu Bar » switches. macOS guards it like any other app's data: it
/// opens once the person picks the file in an open panel (kept as a
/// bookmark), or with Full Disk Access. Reads and writes go through the
/// preferences daemon, as System Settings' own do, so Control Center sees each
/// change at once (measured on macOS 27.0: an icon goes and comes back in
/// place). Reading is not enough: a Mac can let an app read the list and
/// still refuse its changes, so the access is only « full » once a write went
/// through.
enum ForkMenuCurtainAppList {
    static var fileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            "Library/Group Containers/group.com.apple.controlcenter/Library/Preferences/group.com.apple.controlcenter.plist")
    }

    private static let key = "trackedApplications" as CFString

    /// Where the access stands now. Checking the write leaves a value in
    /// Control Center's preferences and takes it away at once.
    static func access() -> ForkMenuCurtainAccess {
        withAccess { () -> ForkMenuCurtainAccess? in
            ForkMenuCurtainAccess(canRead: readList() != nil, canWrite: canWrite())
        } ?? .none
    }

    /// What came of the open panel.
    enum Request: Equatable {
        /// The list takes changes now.
        case granted
        /// The file was picked, but macOS only applies it once this app
        /// starts again (measured on macOS 27.0 with an app never let in).
        case needsRelaunch
        /// Cancelled, or another file picked.
        case cancelled
    }

    /// Asks the person to pick the file, and keeps the choice.
    @discardableResult
    static func requestAccess(message: String, prompt: String) -> Request {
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
              url.standardizedFileURL.path == fileURL.standardizedFileURL.path else { return .cancelled }
        if let bookmark = try? url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil,
                                                relativeTo: nil) {
            UserDefaults.standard.set(bookmark, forKey: ForkDefaultsKey.menuCurtainAppListBookmark)
        }
        let full = withAccess(url) { readList() != nil && canWrite() } ?? false
        return full ? .granted : .needsRelaunch
    }

    /// Opens System Settings at Full Disk Access, the other way macOS opens the list.
    static func openFullDiskAccess() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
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
            guard CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) else {
                // Refused: the list read back in this process must stay what macOS holds.
                if let original = ForkMenuCurtainTrackedList.encode(list) {
                    CFPreferencesSetValue(key, original as CFData, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
                }
                return nil
            }
            return result.changed
        }
    }

    private static var domain: CFString { fileURL.deletingPathExtension().path as CFString }

    /// Through the preferences daemon only, as the writes: reading the file
    /// itself could work where the daemon refuses this app.
    private static func readList() -> [Any]? {
        CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        guard let data = CFPreferencesCopyValue(key, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost) as? Data
        else { return nil }
        return ForkMenuCurtainTrackedList.decode(data)
    }

    private static let probeKey = "VorssaintCurtainAccessCheck" as CFString

    /// Writes a value of its own and takes it away: true only if macOS took both.
    private static func canWrite() -> Bool {
        CFPreferencesSetValue(probeKey, kCFBooleanTrue, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        let wrote = CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        CFPreferencesSetValue(probeKey, nil, domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        let removed = CFPreferencesSynchronize(domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        return wrote && removed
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
