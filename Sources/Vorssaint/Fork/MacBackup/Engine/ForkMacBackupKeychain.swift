// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Martial

import Foundation

/// The repository's secrets, one account per secret and repository
/// (`repo-password#<key>`, `s3-secret#<key>`), in one owner-only file of the
/// app's container: `~/Library/Application Support/<bundle id>/MacBackupSecrets.json`,
/// mode 0600, kept like the meeting exporters' (`ForkMeetingKeychain`).
///
/// Not the login Keychain any more: the fork is signed without an Apple team,
/// so the Keychain tied each item to one build and asked for the session's
/// password after every update, once per secret, for the agent as for the
/// Settings. The file asks nothing, and the night backup reads it with the
/// screen locked as it read the Keychain.
///
/// - **Copied on first use**: a secret the file lacks but the Keychain of an
///   earlier version has (service `<bundle id>.macbackup`) is read there one
///   last time (macOS may ask once more) and kept in the file, which answers
///   from then on. `delete` erases both copies.
/// - What it gives up: any process of this account may read the file, as it
///   may the rest of the container. Kopia's own config keeps no credential
///   (`--no-use-keychain`, credentials passed at each `connect`).
/// - Never logs a secret, nor an account's value.
final class ForkMacBackupKeychain: ForkMacBackupSecrets {
    let service: String
    private let store: ForkMeetingKeychain

    /// `file` nil (outside a real bundle): only the Keychain of earlier
    /// versions is looked at, and nothing is kept.
    init(service: String, file: URL?, timeout: TimeInterval = 30) {
        self.service = service
        store = ForkMeetingKeychain(service: service, file: file, timeout: timeout)
    }

    static func forCurrentBundle() -> ForkMacBackupKeychain {
        ForkMacBackupKeychain(
            service: ForkMacBackupSecretKind.service(bundleID: Bundle.main.bundleIdentifier ?? "swishsaint"),
            file: PrivateFileStore.containerURL?.appendingPathComponent("MacBackupSecrets.json"))
    }

    // MARK: ForkMacBackupSecrets

    func exists(_ kind: ForkMacBackupSecretKind, repositoryKey: String) -> Bool {
        store.exists(kind.account(repositoryKey: repositoryKey))
    }

    func read(_ kind: ForkMacBackupSecretKind, repositoryKey: String) -> ForkMacBackupSecretRead {
        switch store.read(kind.account(repositoryKey: repositoryKey)) {
        case .found(let data):
            guard let text = String(data: data, encoding: .utf8), !text.isEmpty else { return .failed }
            return .found(text)
        case .missing:
            return .missing
        case .failed:
            return .failed
        }
    }

    @discardableResult
    func save(_ value: String, kind: ForkMacBackupSecretKind, repositoryKey: String) -> Bool {
        guard !value.isEmpty, store.save(Data(value.utf8), account: kind.account(repositoryKey: repositoryKey)) else {
            return false
        }
        return read(kind, repositoryKey: repositoryKey) == .found(value)
    }

    @discardableResult
    func delete(_ kind: ForkMacBackupSecretKind, repositoryKey: String) -> Bool {
        store.delete(kind.account(repositoryKey: repositoryKey))
    }
}
