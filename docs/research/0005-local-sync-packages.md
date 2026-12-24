# Packages for syncing two phones on the same network

Checked 2026-12-24 for ADR 0064. Sources are pub.dev pages and their API, Maven Central and Apple's technote. No package was run on a phone.

## Finding

No established package does the whole job (scan, connect, encrypt, send, merge) between Android and iPhone. The only ones that try are months old and almost unused. Small, proven parts cover it: a QR scanner, `dart:io` sockets, and `sodium`, which the app already has.

| Package | Version | Downloads, 30 days | Verdict |
|---|---|---|---|
| `flutter_lan_sync` | 0.1.5, first release 2026-09-23 | 127 | Closest match, encrypted. No QR pairing listed; needs an app-wide secret, brings its own merge and `sqflite` |
| `offline_link` | 0.1.0, the only release | 555 | iPhone to Android works, but its local network traffic is unencrypted |
| `passnote` | 1.2.0, first release 2026-10-21 | 545 | A whole sync engine with its own storage; would replace Drift and our merge |
| `nearby_service` | 0.2.1 | 934 | No Android to iPhone |
| `nearby_connections` | 4.3.0 | 10,138 | Android only |
| `iroh_flutter` | 1.7.0, first release 2026-06-24 | 1,532 | Encrypted, also works across the internet. Android builds need a Rust toolchain |
| `flutter_webrtc` | 1.8.0 | 749,406 | Mature, but built for calls. Its Android library is a 49 MB download before per-device splitting, and needs a scan each way |
| `mobile_scanner` | 7.5.1 | 2,809,072 | The QR scanner. Adds about 3 to 10 MB on Android, or about 600 KB if Google Play Services fetches the scanner on first use |
| `sodium` | 4.1.5+3, already used | | Has `secretStream`, which encrypts a stream in chunks |

## Local network permission

- **iOS**: making a TCP connection needs local network access; listening for and accepting one doesn't. So only the phone that scans asks. Source: Apple TN3179.
- **Android**: `ACCESS_LOCAL_NETWORK` applies to apps targeting API 37 or higher. Flutter 3.50.3 targets 36.

## Not checked

- What `flutter_webrtc` really adds to a Qirsh release build.
- Speed and reliability between real phones.

Sources: https://pub.dev, https://repo1.maven.org/maven2/io/github/webrtc-sdk/android/, https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy, https://developer.android.com/privacy-and-security/local-network-permission
