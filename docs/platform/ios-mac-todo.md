# iOS work that needs a Mac

Everything so far was built and tested on Windows, which can't build iOS. The items below were written from the plugin docs, but have never been built or run. Do them in one sitting on a Mac with Xcode and a real iPhone. The simulator can't test share sheets, notifications on a locked screen, or Face ID properly.

## 1. Build and run at all

- `fvm flutter build ios --debug` and run on a device. Fix signing (team, bundle id `com.qirsh.app`).
- Check that native libraries link: SQLCipher (via the sqlite3 build hook) and `sodium` (the Sumo build is needed for Argon2id later).
- Open an existing database and confirm the key is read from the **Keychain** (ADR 0008). Confirm the database file is excluded from iCloud backup, matching Android, where Auto Backup is off.
- Fonts: confirm IBM Plex Sans and IBM Plex Sans Arabic load from the bundled assets (ADR 0014) with no network.

## 2. Text import (#9; ticket stays open)

- **qirsh:// link:** verify the URL scheme in `ios/Runner/Info.plist`. `qirsh://import?text=...` from Safari or Notes should create a Pending Entry (ADR 0022).
- **Share extension (not built):** add a Share Extension target in Xcode for `flutter_sharing_intent`, following the iOS setup in its README (it differs from the package used before): App Group, `NSExtensionActivationRule` for text only, and a matching bundle id suffix. Share text from Messages or Notes and confirm a Pending Entry appears and is deduped. This is the item that keeps #9 open.
- **Opening a `.qirsh` Backup (#139, ADR 0043):** `Info.plist` declares the type `com.qirsh.app.backup` and opens it. Check that Files, Mail and AirDrop offer Qirsh for a `.qirsh` file, both with the app closed and running; that it asks once; that no copy stays in `Library/Caches/FSIShares`, nor in `Documents/Inbox`; and that a `qirsh://` link still imports once.
- **Shortcuts:** check the facts in `docs/research/0001-open-facts.md`. Can a "Message" personal automation run without asking, and can it pass the message text to `qirsh://import`? Write down the steps for users if it works.

## 3. Reminders (#10)

- Verify the `flutter_local_notifications` iOS setup in `AppDelegate`/`SceneDelegate`, and the permission prompt wording.
- Confirm all four reminder types fire: rule, card Due Day, Inbox and Goal, and that tapping a Goal's opens that Goal, also when Qirsh was closed (ADR 0054). Check that only a Goal's shows an amount on the locked screen, and that "I paid" removes the card reminders.
- Check the 64-pending-notification limit. The plan caps at 40 (ADR 0024).

## 4. Later tickets that will add to this list

- App Lock (#17): Face ID permission string (`NSFaceIDUsageDescription`), and biometrics with PIN fallback.
- Location-Based Currency (#21): no GPS in v1, so check that no location permission string is needed.
- Backup export (#18): the share sheet and Files app export path.

## 5. Contact picker (#83)

- `ContactPicker` in `ios/Runner/AppDelegate.swift` has never been compiled. In Split a bill, tap the contacts button: the phone's picker opens without a permission question, a pick adds that name, and Cancel adds nothing.

When an item is verified, tick it here and remove the matching "unverified" note from the ADR or code comment.

## 6. Reading a receipt after leaving Qirsh (#153)

- `qirsh/background` in `ios/Runner/AppDelegate.swift` has never been compiled. Hand over a receipt and leave Qirsh at once: the read goes on for about 30 seconds and its notification comes (ADR 0061). Cut off, it starts again when Qirsh opens.
- On iOS 26 or later, consider `BGContinuedProcessingTask` for reads that need longer.

## 7. Scanning a receipt (#71)

- `flutter_onnxruntime` needs **iOS 16.0**, and the project is on 15.0. Raise `IPHONEOS_DEPLOYMENT_TARGET` to 16.4 in Xcode (ADR 0032's minimum), and the Podfile's platform with it. It may also want `use_frameworks! :linkage => :static`.
- Scan with the camera and from the gallery. The camera asks once, with the text in `Info.plist`; the gallery should not ask at all.
- Check an iPhone photo (HEIC) can be read, and time one receipt.

## 8. Downloading the on-device model (#69)

- `qirsh/phone` in `ios/Runner/AppDelegate.swift` has never been compiled. Check the memory and free space it gives.
- Download the model, leave Qirsh, lock the phone, and lose Wi-Fi for a while: it goes on by itself and is checked the next time Qirsh opens. Pause and resume keep what arrived.
- Check that the file is excluded from iCloud backup.

## 9. Running the on-device model (#70)

- `flutter_edge_ai_litertlm` needs static pods (`use_frameworks! :linkage => :static`) and iOS 15 or later.
- Add `Runner.entitlements` with `com.apple.developer.kernel.extended-virtual-addressing` and `com.apple.developer.kernel.increased-memory-limit`, both true, and set `CODE_SIGN_ENTITLEMENTS`. Without them iOS closes Qirsh when the model loads. The identifier needs the same capabilities.
- Scan a receipt with the beta on, and time it. Leave Qirsh while it reads: iOS stops it after about 30 seconds, and the next try uses the rules alone.

## 10. Bank messages through Shortcuts (#81)

Settings → Reading → Bank Messages shows the steps. "Import to Qirsh" is an App Intent in `AppDelegate.swift`, for iOS 16 and newer; on iOS 15 only "Open URLs" with `qirsh://import?text=...` works.

- It builds, and Shortcuts finds "Import to Qirsh" when searching for Qirsh.
- **Open Shortcuts** opens the app. If not, add `shortcuts` to `LSApplicationQueriesSchemes`.
- Follow the steps word for word with a real bank message. Correct any step whose words or order differ, in English and Arabic: the Arabic names of the Shortcuts app's buttons are translated, not looked up.
- The Message trigger can hand the text to the action, and it runs without asking.
- One message gives one Entry in the Inbox, with Qirsh open, in the background and closed. Text with `+`, `&`, `%`, Arabic and line breaks arrives whole.
- With the phone locked: what happens to the message? It must not get lost silently.
- With App Lock on, the Entry waits in the Inbox behind the lock.
