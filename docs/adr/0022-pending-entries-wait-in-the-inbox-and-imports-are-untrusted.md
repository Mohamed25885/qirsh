# Pending Entries wait in the Inbox, and imported text is untrusted

An Entry is **Confirmed** or **Pending** (`entries.status`, schema version 9; every older Entry is Confirmed). A Pending Entry is one Qirsh made or imported by itself. **It counts toward nothing**: not a balance, not Home's totals, not a Category's spending, not the list a Refund links to, and it is not in the Entries tab. Every query that adds money up filters on `status = 'confirmed'`, so a new report has to do the same. It shows only in the **Inbox**, as the amount it would be ("projected"). It **never confirms or expires by itself**: only the user's Confirm does, and Discard is the same delete marker as any delete (ADR 0019), so Recently deleted can bring it back to the Inbox.

**Confirm** changes `status`, takes a new HLC stamp, and needs the same things a Confirmed save needs. A foreign-currency Pending Entry that had no rate to hand is stored without a Day's Rate (the import must not fail for being offline); Confirm then uses the rate the user typed, else the fetched or cached one, else it stays Pending and says a rate is needed (ADR 0017). Confirm is refused when one of the Entry's Accounts has been deleted, as Restore is. A Pending Entry can be edited first, with the same edit screen as any Entry.

## Importing text

**Amended by ADR 0058:** text written like a bank's message is read by the Bank Message rules instead. It makes a Pending Entry of any kind, a Review Item when it is unclear, or nothing. The rest of this section still holds.

**Amended 2026-12-31 by ADR 0067:** a line the user typed outside Qirsh is never dropped. One that can't be read is kept in the Inbox, under "To check".

Three ways in, one path: **share to Qirsh**, the **`qirsh://import?text=...` link**, and **paste in the Inbox**. All run the quick-entry parser (ADR 0021) with the user's current Accounts, Categories and corrections, and save a **Pending Expense**, never a Confirmed one. Text the parser can't read clearly saves nothing and says so; a line is never guessed.

**Imported text is untrusted input**, whoever sent it (a message, a web page, another app, a crafted link). So:
- A link is accepted only as scheme `qirsh`, host `import`, no other path, and exactly one query parameter, `text`, once. Anything else is dropped without an error screen. Unknown extra parameters are refused, not ignored, so a future parameter can't be smuggled past an older app.
- Text is capped at 500 characters (a bank SMS is under 200). Longer is refused, not truncated, because a cut-off amount would be a wrong amount. Control characters other than spaces and newlines refuse it too; newlines become spaces.
- A link never opens a screen that writes, and never confirms. The worst a hostile link can do is add one Pending Entry the user discards.
- A malformed link, a bad percent-escape or a missing parameter never throws into the UI.

**Amended 2027-01-01 by ADR 0068:** a photo can be shared too, on an iPhone as a `qirsh://receipt` link. It is read as a receipt.

## Platform wiring

- **Packages.** `app_links` (7.x, last published 2026-10, 4M downloads a month, 160/160 pub points) for the `qirsh://` link on Android and iOS. `flutter_sharing_intent`, pinned to exactly 3.1.1, for text shared from other apps and for files opened with Qirsh (ADR 0043). It replaced `receive_sharing_intent`, which has a known problem with no fix (CVE-2026-60117, versions 1.4.1 to 1.9.0) (2026-12-22). The pin is exact because the plugin handles untrusted files: read its changes before moving it. Both are plugins, so the code reaches them only through one small interface, `IncomingSource` (`features/inbox/incoming.dart`), and tests use a fake one. The app compiles against `compileSdk` 37 because `flutter_local_notifications` needs it (`targetSdk` is unchanged). `flutter_deeplinking_enabled` (Android) and `FlutterDeepLinkingEnabled` (iOS) are off, as app_links documents, so Flutter does not also route the link into the Navigator.
- **Each thing once.** Both plugins report every link and file that is opened. `app_links` is the one for links and ignores `content` and `file` addresses; the sharing plugin is the one for shared text and opened files, and its opened links are ignored. Shared text that is a web link is still text.
- **Shared text is never logged.** `main` starts listening before anything else, because the sharing plugin writes a share that nobody listens for to the system log. The plugin also keeps a log file of its own: it is cleared after every share, file and link. Errors are logged by their type only, as their message may quote the text.
- **Android.** `MainActivity` gets an intent filter for `ACTION_SEND` with `text/plain`, and one for `VIEW` of `qirsh://import`. Both go to the running activity. It is `singleTask`, so an app that opens a file or link inside its own window can't start a second Qirsh on the same database. The activity stays **exported**: a custom scheme can't be verified like an https App Link, so any app can send it an intent. That is accepted because the worst case is one Pending Entry the user discards.
- **iOS: the URL scheme is declared, the share extension is not.** `Info.plist` declares the `qirsh` URL scheme, which is all an iOS Shortcut needs (`Open URLs` on `qirsh://import?text=...`). A share extension is a second Xcode target (its own Info.plist, `ShareViewController`, an App Group and entitlements) and its project file can't be edited reliably, or built, from Windows. **The iOS share extension is NOT built yet** (superseded: it is written since 2026-12-24, see the note at the end; it needed a second Xcode target and a Mac to build and verify), so iOS has only the URL scheme for now, and nothing in the iOS code claims otherwise. Until it is, on iPhone use the Shortcut, or paste in the Inbox. `docs/research/0001-open-facts.md` lists what is still unconfirmed about Shortcuts (whether the Message trigger can pass the message text on, and any confirmation prompt when a Shortcut opens a custom scheme): test those on a device. **The whole iOS config is unverified.**

- **Nothing is dropped.** The listener sits above onboarding. Text or a link that arrives before the app is ready (cold start, onboarding not finished) is held in memory, in order, and imported once settings exist; if it then can't be imported the user is told. The same text or link arriving twice within 5 seconds (the plugin can report the one that started the app both as initial and as streamed) imports once. The hold is in memory only: a share waiting when the app is killed during onboarding is lost.

## Consequences

- Schema version 9 adds `entries.status`, with a migration and a migration test.
- Only quick-entry imports are Pending today. Recurring Rules and Installments (later tickets) create Pending Entries through the same repository call and show in the same Inbox.
- A `qirsh://` link is public to every app on the phone. That is why it can only add a Pending Entry.

**Changed 2026-12-31 (#182):** the Inbox has no Paste any more, at the user's request: its icon was misleading. Sharing to Qirsh and the `qirsh://import` link remain.

**Changed 2026-12-24 (#81), after the first try on an iPhone:** iOS has a share extension now (`ios/ShareExtension`). It hands shared text over as a `qirsh://import?text=...` link, so there is still one way in and one check. It uses no App Group, which not every Apple ID can sign. Bank messages from Shortcuts no longer come as a link (ADR 0033).
