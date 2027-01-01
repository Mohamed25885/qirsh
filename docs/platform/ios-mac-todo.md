# iOS work that needs a Mac

Qirsh is developed on Windows. GitHub's Mac built it, and it started on a simulated iPhone (2026-12-24), but nothing below was tried yet. Do it in one sitting with a real iPhone. The simulator can't test share sheets, notifications on a locked screen, or Face ID properly.

## 1. Build and run at all

There was a GitHub workflow that built the app on a Mac and started it on a simulated iPhone. The user had it removed on 2026-12-24. To build without a Mac again, bring it back with `git show 096f37e:.github/workflows/ios.yml`. Signing, and everything a real phone does, still needs you.

What is set up already: the bundle id (`com.qirsh.app`), iOS 16.4 as the minimum (ADR 0032), the icon and launch screen, every permission text in `Info.plist`, the `qirsh://` links, the `.qirsh` file type, notifications, the memory entitlements for the on-device model, and keeping the data out of iCloud. There is **no Podfile, on purpose**: every plugin supports Swift Package Manager, which Flutter uses by default. If Flutter does ask for CocoaPods, a plugin changed.

1. Install Xcode from the App Store, open it once, and let it add the iOS platform. Then `sudo xcodebuild -license accept`.
2. Install Homebrew (brew.sh), then `brew tap leoafarias/fvm` and `brew install fvm`.
3. Clone the repository. In its folder: `fvm install`, then `fvm flutter doctor`, then `fvm flutter pub get`.
4. Try the simulator first, which needs no signing: `open -a Simulator`, then `fvm flutter run`. The camera and the on-device model don't work well there.
5. For the iPhone: `open ios/Runner.xcworkspace`. Under Runner > Signing & Capabilities pick your **Team** (add your Apple ID under Xcode > Settings > Accounts).
6. Plug the iPhone in and trust the Mac. Turn on Settings > Privacy & Security > Developer Mode on it.
7. `fvm flutter run --release`, and pick the iPhone. The first build downloads native libraries, so it needs the internet and takes long. If iOS doesn't trust the app yet: Settings > General > VPN & Device Management.

**Without a Mac:** that workflow makes `Qirsh-unsigned`, an install file (`.ipa`). A tool such as Sideloadly or AltStore signs it with your Apple ID and installs it from Windows. The memory entitlements may get lost that way, so the on-device model may not run.

If it doesn't build:

- **"Personal development team doesn't support ..." or a provisioning error naming memory or virtual addressing:** delete the `CODE_SIGN_ENTITLEMENTS` line in `ios/Flutter/Debug.xcconfig` and `Release.xcconfig`. Everything but the on-device model works without it. It isn't known whether a free Apple ID may use them.
- **The bundle id is taken:** change `com.qirsh.app` under Signing & Capabilities.

With a free Apple ID the app stops opening after 7 days, until it is installed again.

Then check:

- Native libraries load: SQLCipher (the sqlite3 build hook), `sodium`, ONNX Runtime and LiteRT-LM.
- Open an existing database and confirm the key is read from the **Keychain** (ADR 0008). `AppDelegate` marks the whole Application Support folder, with the database and the model, as not for iCloud: confirm it.
- Fonts: confirm IBM Plex Sans and IBM Plex Sans Arabic load from the bundled assets (ADR 0014) with no network.

## 2. Text import (#9; ticket stays open)

- **qirsh:// link:** verify the URL scheme in `ios/Runner/Info.plist`. `qirsh://import?text=...` from Safari or Notes should create a Pending Entry (ADR 0022).
- **Share extension** (`ios/ShareExtension`): written on Windows, project file included, and never built. Share text from Messages or Notes: Qirsh is among the apps, opens, and the text is in the Inbox. A free Apple ID counts it as one more app ID.
- **Opening a `.qirsh` Backup (#139, ADR 0043):** `Info.plist` declares the type `com.qirsh.app.backup` and opens it. Check that Files, Mail and AirDrop offer Qirsh for a `.qirsh` file, both with the app closed and running; that it asks once; that no copy stays in `Library/Caches/FSIShares`, nor in `Documents/Inbox`; and that a `qirsh://` link still imports once.
- **Shortcuts:** check the facts in `docs/research/0001-open-facts.md`. A "Message" automation hands its text to the "Import to Qirsh" action, not to `qirsh://import` (section 10). Check that it runs without asking and with the phone locked.

## 3. Reminders (#10)

- Verify the `flutter_local_notifications` iOS setup in `AppDelegate`/`SceneDelegate`, and the permission prompt wording.
- Confirm all four reminder types fire: rule, card Due Day, Inbox and Goal, and that tapping a Goal's opens that Goal, also when Qirsh was closed (ADR 0054). Check that only a Goal's shows an amount on the locked screen, and that "I paid" removes the card reminders.
- Check the 64-pending-notification limit. The plan caps at 40 (ADR 0024).

## 4. Later tickets that will add to this list

- App Lock (#17): Face ID permission string (`NSFaceIDUsageDescription`), and biometrics with PIN fallback.
- Location-Based Currency (#21): no GPS in v1, so check that no location permission string is needed.
- Backup export (#18): the share sheet and Files app export path.

## 5. Contact picker (#83)

- `ContactPicker` in `ios/Runner/AppDelegate.swift` has never been tried. In Split a bill, tap the contacts button: the phone's picker opens without a permission question, a pick adds that name, and Cancel adds nothing.

When an item is verified, tick it here and remove the matching "unverified" note from the ADR or code comment.

## 6. Reading a receipt after leaving Qirsh (#153)

- `qirsh/background` in `ios/Runner/AppDelegate.swift` has never been tried. Hand over a receipt and leave Qirsh at once: the read goes on for about 30 seconds and its notification comes (ADR 0061). Cut off, it starts again when Qirsh opens.
- On iOS 26 or later, consider `BGContinuedProcessingTask` for reads that need longer.

## 7. Scanning a receipt (#71)

- Scan with the camera and from the gallery. The camera asks once, with the text in `Info.plist`; the gallery should not ask at all.
- Check an iPhone photo (HEIC) can be read, and time one receipt.
- Share a photo from Photos, and a screenshot right after taking it: Qirsh is among the apps, opens, and says it reads the receipt (ADR 0068). Try it with Qirsh closed, open, and with App Lock on.

## 8. Downloading the on-device model (#69)

- `qirsh/phone` in `ios/Runner/AppDelegate.swift` has never been tried. Check the memory and free space it gives.
- Download the model, leave Qirsh, lock the phone, and lose Wi-Fi for a while: it goes on by itself and is checked the next time Qirsh opens. Pause and resume keep what arrived.

## 9. Running the on-device model (#70)

- `ios/Runner/Runner.entitlements` asks for more memory and address space. Without them iOS may close Qirsh when the model loads.
- Scan a receipt with the beta on, and time it. Leave Qirsh while it reads: iOS stops it after about 30 seconds, and the next try uses the rules alone.

## 10. Bank messages through Shortcuts (#81)

Settings → Reading → Bank Messages shows the steps. "Import to Qirsh" is an App Intent in `AppDelegate.swift`: it keeps the message in a file, which Qirsh reads and deletes when it next opens. Shortcuts finds the action, and Sender takes only contacts (tried on an iPhone, 2026-12-24).

- An automation with only **Message Contains** works, and runs without asking and without opening Qirsh, also while the phone is locked.
- Each message gives one Entry in the Inbox the next time Qirsh opens. Text with `+`, `&`, Arabic and line breaks arrives whole.
- Run from the iPhone's search, with no text, the action asks "What does your bank's message say?" in iOS's own prompt, without opening Qirsh (#183). The automation still runs without asking.
- With App Lock on, the Entry waits in the Inbox behind the lock.
- Correct any step whose words differ, in English and Arabic: the Arabic names of the Shortcuts app's buttons are translated, not looked up.

## 11. Quick entry without opening Qirsh (#187)

"Add to Qirsh" is an App Intent with an App Shortcut in `AppDelegate.swift` (ADR 0067). It builds, and it ran from Shortcuts on the owner's iPhone (2026-12-31).

- It builds, and "Import to Qirsh" and an existing bank automation work as before.
- Open Qirsh once, so it can tell iOS the reminder times. Then "Add to Qirsh" is found in the iPhone's search, by Siri ("Add to Qirsh"), in Shortcuts and for the Action Button, each time in English and Arabic.
- It asks "What did you buy?" in iOS's own prompt, and Qirsh doesn't open. An empty answer is asked for again or keeps nothing.
- Hold Qirsh's icon: "Add to Qirsh" opens Qirsh with the box over it, with Qirsh closed, in the background, and with App Lock on, which must stay locked. After Done the line is in the Inbox without reopening Qirsh.
- On a locked phone: whether iOS shows the prompt, and that the line is there after unlocking.
- "20 biscuits" becomes a Pending Expense with the time it was typed; "biscuits" and "20" wait under "To check".
- With nothing else waiting, a line typed while Qirsh is closed gives a reminder at the next Inbox time. Opening Qirsh first leaves only one.

## 12. Before the App Store

Not needed to run it on your own iPhone:

- A privacy manifest (`PrivacyInfo.xcprivacy`) in the Runner target. Qirsh reads the free disk space, which Apple wants a reason for.
- `ITSAppUsesNonExemptEncryption` in `Info.plist`: the owner's answer to Apple's encryption question.
- The permission texts in Arabic (`InfoPlist.strings`).
