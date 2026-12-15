// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Martial

import Foundation

/// The exporters' secrets in their owner-only file (`ForkMeetingKeychain`):
/// saved, read, replaced and erased there; a file it cannot read is never
/// written over. The service is one no Keychain has, so nothing is copied
/// from there and no dialog can show.
enum ForkMeetingSecretsTests {
    static func run(_ suite: TestSuite) {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("fork-meeting-secrets-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("MeetingSecrets.json")
        let store = ForkMeetingKeychain(service: "swishsaint.tests.\(UUID().uuidString)", file: file, timeout: 5)
        let token = "castral-token#A"

        suite.expect(store.read(token) == .missing && !store.exists(token) && store.delete(token),
                     "without a file, a secret is missing and erasing it is done")
        suite.expect(store.save(Data("first".utf8), account: token) && store.read(token) == .found(Data("first".utf8))
                        && store.exists(token),
                     "a saved secret reads back")
        let mode = (try? FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int) ?? nil
        suite.expect(mode == 0o600, "the file is the owner's alone")
        suite.expect(store.save(Data("second".utf8), account: token) && store.save(Data("{\"a\":1}".utf8), account: "exporters")
                        && store.read(token) == .found(Data("second".utf8)),
                     "saving again replaces it, beside the other accounts")
        suite.expect(!store.save(Data(), account: token) && !store.save(Data([0xFF, 0xFE]), account: token)
                        && store.read(token) == .found(Data("second".utf8)),
                     "an empty secret or one that is not text is refused and changes nothing")
        suite.expect(store.delete(token) && store.read(token) == .missing && store.read("exporters") == .found(Data("{\"a\":1}".utf8)),
                     "erasing one leaves the others")

        try? Data("not json".utf8).write(to: file)
        suite.expect(store.read("exporters") == .failed && !store.save(Data("x".utf8), account: token)
                        && (try? String(contentsOf: file, encoding: .utf8)) == "not json",
                     "a file it cannot read fails and is never written over")

        let nowhere = ForkMeetingKeychain(service: "swishsaint.tests.\(UUID().uuidString)", file: nil, timeout: 5)
        suite.expect(nowhere.read(token) == .failed && !nowhere.save(Data("x".utf8), account: token),
                     "outside a real bundle, nothing is kept")

        runMacBackup(suite, folder: folder)
    }

    /// The Mac backup's secrets (`ForkMacBackupKeychain`) in their own file of
    /// the same kind: no Keychain, so no prompt after an update.
    private static func runMacBackup(_ suite: TestSuite, folder: URL) {
        let file = folder.appendingPathComponent("MacBackupSecrets.json")
        let secrets = ForkMacBackupKeychain(service: "swishsaint.tests.\(UUID().uuidString)", file: file, timeout: 5)
        let key = "s3-0123456789abcdef"

        suite.expect(secrets.read(.repositoryPassword, repositoryKey: key) == .missing
                        && !secrets.exists(.repositoryPassword, repositoryKey: key),
                     "backup: nothing saved reads as missing")
        suite.expect(secrets.save("pass word", kind: .repositoryPassword, repositoryKey: key)
                        && secrets.save("s3cret", kind: .s3SecretKey, repositoryKey: key)
                        && secrets.read(.repositoryPassword, repositoryKey: key) == .found("pass word")
                        && secrets.read(.s3SecretKey, repositoryKey: key) == .found("s3cret")
                        && secrets.exists(.s3SecretKey, repositoryKey: key),
                     "backup: both secrets read back from the file")
        let entries = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([String: String].self, from: $0) }
        suite.expect(entries?.keys.sorted() == ["repo-password#\(key)", "s3-secret#\(key)"],
                     "backup: one entry per secret and repository, under its account")
        let mode = (try? FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int) ?? nil
        suite.expect(mode == 0o600, "backup: the file is the owner's alone")
        suite.expect(!secrets.save("", kind: .repositoryPassword, repositoryKey: key)
                        && secrets.read(.repositoryPassword, repositoryKey: key) == .found("pass word"),
                     "backup: an empty secret is refused and changes nothing")
        suite.expect(secrets.delete(.s3SecretKey, repositoryKey: key)
                        && secrets.read(.s3SecretKey, repositoryKey: key) == .missing
                        && secrets.read(.repositoryPassword, repositoryKey: key) == .found("pass word"),
                     "backup: erasing one secret leaves the other")
    }
}
