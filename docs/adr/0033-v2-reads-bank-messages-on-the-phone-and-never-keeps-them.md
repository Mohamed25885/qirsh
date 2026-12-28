# v2 reads bank messages on the phone and never keeps them

**Status:** accepted (2026-12-19), for v2. Facts: docs/research/0001-open-facts.md §1 (iOS Shortcuts) and §5 (Google Play SMS policy). Builds on ADR 0022 (imports are untrusted and land as Pending) and ADR 0031 (the Reading Model).

**Amended 2026-12-28:** Qirsh remembers what a bank's way of writing meant, still without keeping any of its text (ADR 0066).

A **Bank Message** (a bank's SMS, or a banking app's notification) becomes a Pending Entry in the Inbox, read by the Reading Model on the phone. Without a Reading Model, nothing is read.

- **Android, two routes, both built.**
  - The **SMS permission** (`READ_SMS`, `RECEIVE_SMS`). Google Play allows it only through its "SMS-based money management" exception, after a declaration and a review that may refuse it. The review is dealt with later; the feature is built now.
  - A **notification listener** for banking apps, and for the Messages app when the SMS permission isn't granted. The user turns it on in Android's settings. It sees only new notifications.
  - Both are switched on from Qirsh's Settings.
- **iOS** has no way to read SMS. Qirsh offers a guided setup for a Shortcuts **Message** automation (run without asking) that hands the text to an **"Import to Qirsh" App Intent**, with the existing `qirsh://import` link as the fallback. Changed 2026-12-23, when the user asked to have everything built before trying an iPhone: the setup and the action are written first, and tested on a real iPhone before a release has them. **Changed 2026-12-24, after the first try on an iPhone:** the action no longer opens Qirsh, which got in the user's way at each message. It keeps the text in a file that iOS encrypts and leaves out of backups; Qirsh reads the files when it next opens and deletes each one at once, as it does with Android's notifications (ADR 0059). They go straight to the bank rules. The automation filters by **Message Contains**, because iPhone's **Sender** only takes contacts, and a bank is none.
- **Watched Senders are optional.** If the user picks senders or apps, only those are read. If they pick none, every message is checked by a cheap rule in our code first (a number with a currency word or symbol, or card digits); only messages that pass reach the model, so friends' texts don't wake it.
- **Never kept.** A message the model says isn't a transaction (one-time codes, adverts, "statement ready") is dropped silently: nothing stored, nothing counted, nothing shown. A message that arrives while Qirsh is closed waits encrypted (in the database, or on an iPhone in a file) only until Qirsh next opens, is read then, and is deleted at once. Only the Pending Entry remains.
- **A declined payment or failed transfer makes no Entry** (approved by the user, 2026-12-23). The bank texts an amount, but no money moved. A **reversal** (a held amount released, or an ATM withdrawal undone) is not a Refund: it cancels the earlier Entry. The Inbox shows it next to that Entry and asks. From the user's research on bank messages, 2026-12-22. ADR 0058 says how it is built, and why an SMS needs no encrypted wait.
- **One message seen twice is one.** The same sender with the same text, or one text a cut-off copy of the other (notifications shorten text), within 2 minutes, is merged silently: it is one message seen by SMS and by notification.
- **A Possible Duplicate is flagged, never merged.** The same bank, the same amount, close in time, but different text; or a Pending Entry matching a Confirmed one (same Account, amount, about the same time). The Inbox marks it "Looks like a duplicate" with a Drop button. Nothing is deleted by Qirsh, because two real purchases of the same amount must never become one.
- **No extra notification.** A new Pending Entry shows on the Inbox badge and through the existing reminder for unconfirmed Pending Entries. Banks already notify the user.
- Imports keep ADR 0022's rules: the 500-character cap, and refusing rather than cutting.

## Later

- **Balance check.** Many bank texts end with "Available balance EGP 12,340". v2 ignores it. Comparing it with the Account balance and warning when they differ is a feature to discuss later.

## Alternatives not taken

- **Only the notification listener.** Lower friction on Play, but it misses texts whose notifications were dismissed or hidden; the user wants both.
- **Merge any same-bank, same-amount messages in a time window.** It would silently merge two real purchases, such as two coffees of the same price.
- **Run the model in the background as each message arrives.** Heavy, and Android may kill it; the short encrypted wait is simpler.
- **A second build outside Google Play** in case the SMS permission is refused: deferred with the Play review.
