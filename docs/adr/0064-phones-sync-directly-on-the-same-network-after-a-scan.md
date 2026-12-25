# Phones sync directly, on the same network, after a scan

v3 lets a person's own phones share the same data. ADR 0002 planned a relay on Cloudflare for this. Decided 2026-12-24: there is **no relay in v3**. The two phones connect to each other over the network they are both on, and nothing passes through a server.

- **One person's phones only.** A Merge combines everything, so this is not a way to share a ledger with someone else.
- **Every Sync starts with a scan.** One phone shows a QR code and the other scans it. The phones keep no list of each other and never look for each other on the network.
- **Sync runs when the user asks**, not in the background. This replaces "automatic" in ADR 0007 and the v1 spec. The merge itself is the one from ADR 0044.
- **Both sides are the Qirsh app on a phone.** No browser or desktop version is planned.
- **The same scan sets up a new phone**, without a Backup file. Onboarding's Welcome step offers "I already use Qirsh on another phone", which brings everything over and skips the Default Currency step. Language and App Lock are still set on each phone (ADR 0011). Backups stay the way back from a lost phone.
- **It lives in Settings**, under Security and backup: "Sync with another phone". The bottom nav doesn't change.
- **A Sync goes both ways, or one way if the user picks that.** Both ways, each phone merges the other's data and they end up the same, apart from Conflicts waiting under Ask me. One way, only the other phone is updated and this one doesn't change. The phone showing the code picks, with both ways preselected, and the scanning phone shows the choice before it starts. Either way it is a Merge: nothing is wiped.
- **The QR code says how to connect and holds no secret that opens the data.** A new phone is also asked for the Passphrase or the Recovery Code, so a photo of the code is not enough. The code also carries a one-time public key, so the secret is sent encrypted, to the phone whose code was scanned.
- **The phones then share one Passphrase and Recovery Code.** The new phone keeps the other's Backup keys, and later Syncs need only the scan: holding the same data key proves both are the user's. If there is no Passphrase yet, the first Sync asks the user to create it, with the screens of the first export (ADR 0043).
- **If the two phones have different Passphrases, the newer one wins.** The phone with the older one asks for the newer one once and uses it from then on. Otherwise a Sync could bring back a Passphrase the user had just replaced. So the Backup keys also record when they were set. If two phones set theirs at the same moment, or neither recorded it, a fixed comparison of the locked keys picks one, so both phones pick the same. Older Backup files still open with the Passphrase they were made with.
- **Change Passphrase gets an "I lost a phone" option**, which also makes a new Recovery Code. Without it the lost phone still has the Recovery Code, and could use it for a later Backup or Sync. What was already on that phone stays there, behind its App Lock and encryption.
- **Each Sync sends the whole database**, sealed like a Backup, not only what changed. It reuses the Backup and Merge code and can't miss a change.
- **All or nothing.** Neither phone changes anything until both have received and checked everything they need. Each then applies its Merge in one transaction.
- **Different database versions never sync, in either direction.** Before any data is sent, both phones stop and say so plainly: which phone needs the update, and that nothing was changed on either.
- **When the phones can't reach each other**, Qirsh explains how to use one phone's hotspot. It doesn't turn one on itself. A Backup file with Merge Import is the fallback.

We chose this over the relay because there is no server to run, pay for or trust. The cost is that phones drift apart until they are next together.

## What we build it from

`mobile_scanner` for the scan (the only new package), `dart:io` sockets for the connection, `sodium` for the encryption, and `BackupRepository` and `MergeRepository` for the data.

## How the two phones talk

Added with #167. `SyncLink` is the connection and `PhoneSync` the conversation.

1. **Connect.** The scanning phone tries every address in the code at once. libsodium's key exchange, with the public key from the code, gives each direction its own key, and its secret stream carries every message. The code is used up once a phone that knows the public key has spoken. Anything else that connects is passed over.
2. **Greet.** Each says its database version, when its keys were set, and the locked data key without its salt. The phone showing the code also says which way the Sync goes. That is enough to see which keys are newer, and no help in guessing a Passphrase.
3. **Agree on the keys**, if they differ. Only the phone whose code was scanned is known for sure, so a secret, or keys someone could guess on, only ever goes to that phone. If its keys win, the secret is typed on the scanning phone and checked by the one showing the code. If the scanning phone's keys win, it hands them over still locked, and the secret is typed on the phone showing the code. After five wrong tries the user has to scan again.
4. **Prove.** Each shows that it holds the data key, with a code made from a key derived from it and both one-time public keys. It can't be used on another connection or sent back.
5. **Send and check.** Each file is opened and brought up to date in a temporary place before the phone says it is ready.
6. **Ready, then go.** The scanning phone says it is ready, and the other answers with "go". Then both merge. Until then the user can stop it on either phone. A cut before "go" changes nothing on either phone. A cut of "go" itself is the moment described under Limits. New keys are saved after the Merge.

A file is at most 256 MB, as for a Backup. A phone that is silent for a minute has left, or five minutes where its user may be reading or typing, or a slow line may still be delivering.

## Considered Options

- **The Cloudflare relay (ADR 0002)**: works when the phones are apart, but needs a server and lasting pairing. It can be added later, as the merge doesn't depend on how the data arrives.
- **Pairing once**: saves the scan, but needs finding each other on the network and a list of phones to manage.
- **WebRTC, or a ready-made sync package**: finding phones, crossing the internet and talking to browsers are what they add, and none is needed here. See the research note below.
- **Sending only the changes**: smaller, but new code that can miss one. It can come later if a full copy proves slow.

## Limits

- Two phones can't be made to commit at the very same instant. If one dies in the moment between both being ready and both having saved, one is updated and the other isn't. No data is damaged, and the next Sync evens them out.
- A network that keeps its devices apart, such as some hotel and café Wi-Fi, blocks this. One phone's hotspot gets around it.
- iOS asks for local network access on the phone that connects, not on the one that listens. Android asks once the app targets Android 17 (API 37).

## Before building

A throwaway prototype comes first: scan, connect and send about 20 MB between a real Android phone and an iPhone, on Wi-Fi and on each phone's hotspot. This is the only part nobody has tried. Two Android phones may go first, but v3 doesn't ship without the iPhone test.

The packages compared are in docs/research/0005-local-sync-packages.md.

## Decided with the designs (#166)

Approved 2026-12-25. The screens are rows 30–34 in `docs/design/screens/`.

- **Sync has its own group** on Security and backup, between Backup and Import. It isn't on the main Settings list.
- **When neither phone has a Passphrase, only the phone that showed the code creates it.** The other then scans a new code. If both created one, the user would have two and one would lose.
- **A connection lost after the scanning phone said it was ready has its own words**: nothing was changed on this phone, the other may already have saved, and another Sync makes them match. "Nothing was changed on either phone" could be false there (see Limits).
- **"I lost a phone" is a switch on Change Passphrase.** The new Passphrase and Recovery Code are kept only when the user taps "I've saved it", so leaving halfway changes nothing.
- **A new phone chooses its digits on the "Everything is here" screen**, because the Default Currency step, where they are normally chosen, is skipped.

## Decided while building the screens (#168)

- **The code reader is inside the app.** `mobile_scanner` can use Google Play Services' copy instead, which saves about 16 MB, but that one may need a download at the first scan, and the phones may have no internet. The bundled reader works offline and on phones without Google.
- **The reader can't report to Google.** ML Kit sends usage figures in the background. The services that would send them are taken out of the Android manifest, so a scan leaves nothing on the network.
- **Connecting is retried for 15 seconds.** An iPhone refuses the connection while its "find devices on your local network" question is open, so the first tries fail for a user who is about to allow it.
- **A refused Local Network on an iPhone looks like phones that can't reach each other.** iOS doesn't tell the app that it was refused. That screen therefore has a way to the phone's settings on a scanning iPhone, and there is no screen of its own for it.
- **A phone that fails on its own**, such as one with no space left, has its own words in the layout of "The Sync stopped". Once it is saving they don't promise that nothing changed, on either phone.
- **Taking a photo of a receipt asks for the camera on Android now**, as it did on the iPhone. An app that declares the camera permission has to. When it is refused, the message points to the Gallery, as before.

## Decided while building the new phone (#169)

- **A new phone runs the same Sync as any other.** It has only the built-in Categories, whose stamps are the oldest possible, so nothing of it wins. It keeps its own identity for its stamps, and makes no Cash Wallet of its own.
- **Onboarding stays open after the data arrived**, for the digits and the App Lock suggestion. If Qirsh is closed in between, it opens on Home: the data is complete, and both are in Settings.
- **"Use a Backup file instead" isn't offered on a new phone**, and neither is showing a code there. Importing comes after Onboarding, and a new phone has nothing to give.
