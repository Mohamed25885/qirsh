# A Backup is one sealed file, opened by the Passphrase or the Recovery Code

A Backup holds every record, delete markers included, in one `.qirsh` file the user keeps where they like. It is the only way back from a lost phone or a forgotten PIN (ADR 0042), so it must restore exactly, on any phone, years later. ADR 0007 says what importing one does.

## The file

- **What is inside** is a copy of the whole database, made by SQLCipher's own export under a random key that travels sealed inside the file. Copying the database rather than listing tables means a new table or column can never be forgotten in a Backup, and an older Backup is brought up to date by the same migrations the app runs on itself. A Backup from a newer Qirsh is refused, with "Update the app". Device preferences, App Lock and the keys are not in the database, so they never travel (ADR 0011). The saved rates do travel: they are in the database, and harmless.
- **How it is sealed**: XChaCha20-Poly1305 with a random 256-bit data key (`sodium`, ADR 0042 uses it too). The data key is stored twice, once locked by the Passphrase (Argon2id, 3 passes over 64 MiB) and once by the Recovery Code, so either opens it alone.
- **What is readable without a key**: that it is a Qirsh Backup, the version, the day it was made and how many records it has, so the warning can show them before the Passphrase is typed. They are authenticated: a changed one makes the Backup refuse to open. The work a file may ask of Argon2id is capped, so a made-up file can't freeze the phone.

## The keys

- **The first export** asks for a Passphrase, shows the Recovery Code, and keeps the keys on the phone (Keystore or Keychain) only once the user says the code is saved. Later exports ask for nothing. A new install starts without keys, also on an iPhone, which keeps the Keychain when an app is deleted.
- **A Passphrase** needs 8 characters that are not the same few repeated. The meter says how strong it is, and never blocks a weak one.
- **The Recovery Code** is 24 characters without the ones that look alike (0 and O, 1 and I). It carries about 120 bits, so it needs no slow hashing. It can be saved as a QR code picture, copied, and shown again from the Security screen.
- **Changing the Passphrase** needs the current one and also makes a new data key, so the old Passphrase can't open later Backups. The Recovery Code stays, so the one already on paper keeps working. Backups made before keep the Passphrase they were made with. (Amended 2026-12-24, for v3: an "I lost a phone" option also makes a new Recovery Code, ADR 0064.)
- **The phone records when its keys were set** (added for v3, #165; a Backup file doesn't say it), so that two phones agree on which are newer. Keys saved before that count as the oldest. Changing the Passphrase always makes newer ones, even when the phone's clock went back.
- **The Recovery Code never goes into a Backup file**, not even locked. Otherwise an old Backup and its old Passphrase would give away the code, which opens later Backups too. A phone that joins by Sync gets it in a separate bundle, locked with the data key. That lock also covers the rest of the bundle, so nobody passing it on can change it.
- **Losing both** means the Backup can't be opened by anyone. The app says so where the code is shown.

## Replace Import

The file is opened, checked and migrated in a temporary encrypted copy first. Only then does one transaction replace every table, so a wrong secret, a damaged file or a crash leaves the phone as it was. The phone keeps its own Backup keys, not the restored Backup's. Then what came due since the Backup was made becomes Pending, as at each start.

## Opening a Backup from another app

Decided 2026-12-22 (#139). A `.qirsh` file can be opened with Qirsh from a file app, instead of being looked for from the Security screen.

- **Android** offers Qirsh for every file of the type `application/octet-stream`. File apps give a `.qirsh` file only that type, without its name (checked on Android 15), so a filter on the extension doesn't work. The price is that Qirsh is also offered for other unknown files; it then says the file isn't a Backup. **iOS** declares the `.qirsh` type (not built or tried yet).
- **It asks twice.** First how: Merge Import, picked to begin with because it wipes nothing, or Replace Import. Then the same sheet as from the Security screen, with the Passphrase and, for Replace Import, the warning. Opening a file never changes anything by itself.
- **It waits** until Qirsh is set up and unlocked, and until an import that is already open is done. The file is kept in memory only: closing the app meanwhile forgets it.
- **No copy stays.** The plugin copies the file into the cache. Qirsh checks its size, reads it and deletes the copy at once, before asking anything, also when it is too large or isn't wanted. Only the plugin's own folders are read or deleted, as another app can name any path. On an iPhone the file is opened in place, so that iOS doesn't leave a copy of its own in `Documents/Inbox` (to be checked on one). If Android kills Qirsh in the middle of the plugin's copy, that copy stays until the plugin clears it, after 7 days; it is encrypted.

## Consequences

- `sodium` 4 includes the Sumo functions Argon2id needs in its mobile builds, with no extra setup in the app beyond the build tools in ADR 0042.
- The whole Backup is in memory while it is made or read. That is fine for tens of thousands of records, not for attachments. When those come, stream the file.
- Opening Qirsh's own QR code picture to restore isn't supported: the code is typed.
