# Bank notifications wait encrypted until Qirsh opens

**Status:** accepted (2026-12-23), for v2 (#79). It builds the notification half of ADR 0033 on the reader of ADR 0058.

Android doesn't keep a notification once it is gone, so Qirsh's notification listener has to keep it until Qirsh opens.

- **What is kept waiting.** The notification's text, the app or sender, and its time, only when it holds a number and came after the switch was turned on. A Messages notification that shows several SMS gives one message for each. Ongoing notifications, group summaries and Qirsh's own are ignored.
- **Which apps.**
  - The Messages app, only while Qirsh has no SMS permission. With it, the SMS itself is read (ADR 0058), so nothing is read twice. That holds even while "Read bank SMS" is off: the user turned SMS off.
  - The apps the user picked among the Watched Senders. With no app picked, the apps whose name looks like a bank's or a wallet's. Any other app is ignored at once: a chat about money is not a Bank Message.
  - Picked apps and picked SMS senders are separate. Picking only an app leaves SMS as they were, and the other way round, so a pick can't silence the other kind.
  - Without the SMS permission Qirsh can't list the SMS senders to pick from.
- **Where it waits.** In a private file of the app, each message encrypted with AES-GCM under a key that never leaves Android's Keystore. ADR 0033 said "in the database", but the database's key belongs to the Flutter side, which isn't running when a notification comes. Without the Keystore, nothing is kept.
- **How long.** Until Qirsh next opens or comes to the front. It goes through the same code as an SMS (same Watched Senders, money check, reader and 2-minute rule) and is deleted once it is read. Android posts a notification again when it changes or the phone restarts, so a 32-bit hash and the time of the last 100 are kept, never their text, to know them again. When saving fails it stays for the next time. When SMS reading is turned on, the SMS that wait as Messages notifications are read as SMS. Turning the switch off, or taking the access back in Android, deletes all that wait and the hashes. Qirsh tells the listener its settings again at each open, so the two can't disagree for long.
- **The switch** opens Android's Notification access, where only the user can allow it. It shows on once they have. Both it and the picked apps are Device preferences (ADR 0011).
- **The app's name is the sender.** "CIB Mobile Banking" finds an Account named "CIB" when the message has no card digits. When two Accounts share a word with it, Qirsh asks.
- The list of apps to pick from is the apps the user can open, which needs no permission to see every package. Those that look like a bank's show first; a search finds any other.

## Alternatives not taken

- **Reading on arrival.** It needs the database's key and a Flutter engine in the background, for every notification.
- **Reading only the notifications still on screen when Qirsh opens.** Nothing would have to be kept, but every dismissed one would be lost.

## Not tested yet

The listener has not run on a real phone with a real banking app, and its Android code has no tests of its own; the tests use a stand-in for it.
