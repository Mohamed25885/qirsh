# The database is SQLCipher, keyed by a random device-only key

The drift database runs on SQLCipher, enabled through the `sqlite3` package's build hook (`hooks: user_defines: sqlite3: source: sqlcipher` in `pubspec.yaml`), because `sqlcipher_flutter_libs` is end-of-life. On first launch the app generates a random 32-byte key with `Random.secure()` and stores it with `flutter_secure_storage`, which keeps it in the iOS Keychain and, on Android, encrypted under a Keystore key. The key never leaves the device: on iOS it uses `first_unlock_this_device`, so it isn't restored to another phone, and on Android both Auto Backup and device-to-device transfer are turned off (`allowBackup="false"`, plus `dataExtractionRules` that exclude every domain). Moving data between phones is the Backup's job (ADR 0007), not the OS backup's. We chose a random key over one derived from the Passphrase so that first launch needs no secret from the user.

## Consequences

- Opening the database refuses to run if `PRAGMA cipher_version` is empty. A plain SQLite build ignores `PRAGMA key` and would write plaintext.
- Android's secure storage has `resetOnError: false`. The default wipes the store when it can't decrypt, which would lose the key and leave the database unreadable without saying why.
- If the key is lost (app data cleared, phone restored from an OS backup), the database on the device can't be opened. Only a Backup can bring the data back. What the app shows in that case isn't decided yet.
- The same per-device store holds the HLC node id.
