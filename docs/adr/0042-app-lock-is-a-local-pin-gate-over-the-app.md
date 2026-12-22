# App Lock is a gate over the app: a hashed PIN on this phone, with the fingerprint beside it

App Lock keeps someone holding an unlocked phone from reading Qirsh. It is a Device preference (ADR 0011) kept as one record in the Keystore or Keychain, next to the database key (ADR 0008): the PIN's hash, how many digits it has, whether the fingerprint opens it too, and the wrong PINs in a row. The PIN itself is never stored. It never travels with a Backup or a Merge.

The database key does not depend on the PIN. The data is already encrypted under a random key that never leaves the phone; deriving a key from 4 to 6 digits would add no strength against someone who can read the Keystore, and would lose everything with a forgotten PIN.

## The rules

- **When it asks**: at launch, and whenever Qirsh comes back after leaving the screen. There is no grace period. A dialog or the notification shade in front of Qirsh covers it with the mark, but does not lock it. On Android 13 and later the app switcher never gets a picture of Qirsh at all, App Lock on or off. Below that the cover is the only guard, and the system may take its picture before the cover is drawn; blocking it fully would block screenshots too.
- **Where it sits**: over every screen, sheet and dialog, which keep their place underneath and can't be seen, focused, read out or reached with the phone's back button. Back leaves Qirsh instead.
- **The PIN** is 4 to 6 digits. With the length known, the last digit submits it; while choosing one, a check key does.
- **The hash** is Argon2id from libsodium (`sodium`, the package the Backup uses too), with its own salt, at the "interactive" cost, worked out away from the UI's thread.
- **Wrong PINs**: five are free. Each one after that waits 30 seconds, then 1, 2, 4, 8 and at most 16 minutes. A try is counted before it is checked, so closing the app doesn't undo it, and the count survives a restart. Leaving Qirsh while a PIN is being checked keeps it locked. A clock set back starts the current wait again. A clock set forward skips it: a known limit, since the phone has no other clock to trust offline.
- **The fingerprint** (or face, whichever the phone has) is offered after the first PIN and asked for once before it is turned on. It only opens Qirsh. Changing the PIN and turning App Lock off always need the PIN.
- **It is suggested once**, at the end of onboarding, and never forced.

## A forgotten PIN

Qirsh can't reset it: there is no account and no server to ask. While the fingerprint is on, it still opens the app, but not the settings behind the PIN. Otherwise the way back is to reinstall and restore a Backup. An iPhone keeps the Keychain when an app is deleted, so a start with no database clears the stored lock. The Security screen says so in plain words.

## Consequences

- `MainActivity` is a `FlutterFragmentActivity`, and the Android themes up to version 30 descend from AppCompat, because the system's fingerprint dialog needs both. iOS has a Face ID reason in `Info.plist`.
- `sodium` compiles libsodium for Android on the developer's machine; on Windows that needs Git Bash and `make`.
- What was stored is read before the first frame, so nothing shows before the lock does.
- The words say "fingerprint" on every phone. An iPhone with Face ID shows its own dialog correctly, but our labels should say Face ID there before an iOS release.
