# The on-device model is a beta: one model, downloaded by the user

Status: accepted (2026-12-23), by the user. ADR 0031 and ADR 0052 stay as they are: this says how the beta differs from them while it is one.

Qirsh reads receipts with OCR and rules (ADR 0062), and Bank Messages with rules (ADR 0052). A language model can help with what they can't read, but none was accurate enough yet to rely on. We build the whole path now, to prove that downloading, storing, running and removing a model works, and make it accurate later.

## Decisions

- **Off until the user turns it on**, in Settings, where it says it is a beta. Off, no model runs and no download starts. The switch is a Device preference (ADR 0011).
- **One model: Gemma 4 E2B** (2.5 GB, Apache-2.0), an exact version of the file on Hugging Face. Another one takes its place in `lib/domain/on_device_model.dart`, without other changes.
- **The user starts the download.** Wi-Fi only unless they say otherwise. It can be paused, and goes on while Qirsh is closed. `background_downloader` does it (ADR 0032), and only `lib/core/model_downloader.dart` knows it.
- **Nothing unchecked is used.** The SHA-256 is part of the app. The file gets its own name only after it matches; one that doesn't is deleted.
- **One model at a time, with no old copy to go back to.** A new one replaces the old once it is checked.
- **Room is looked at first.** The phone needs about 5 GB of usable memory (it is sold as 6 GB or more), since the model takes about 2.2 GB while it runs, and room for the file plus 500 MB. It also needs 64-bit ARM. What a phone doesn't tell is no reason to refuse.
- **Android 11 is the least Qirsh runs on**, for everyone, because the engine needs it. Older phones get no more updates.
- **What the model says about a Bank Message always waits for the user under "To check"**, never as a Pending Entry straight away. A Bank Message that waits for the model is kept encrypted until it was read, then deleted (#70).
- **The rules come first, and the model never overrules them.** The order is OCR, rules, model, checks, user. The model gets the text OCR found, not the photo. An amount, day or name counts only when it is on the receipt or in the message, because a model can make things up. Where it read something else than the rules, both are shown and the user picks.
- **Only what it can help with is asked.** Every receipt, and a Bank Message whose kind or amount isn't clear. When only the Account or the currency is missing, the text isn't kept.
- **It never blocks a read.** If it fails, or closes Qirsh, the rules do that receipt alone the next time. A message is asked about twice at most, then its text is deleted. Turning the beta off or deleting the model deletes every text that waits. A question already on its way ends first, since stopping the engine half-way could close Qirsh, but a message's answer isn't used.
- **The engine and the model can be swapped.** `LanguageModel` (`lib/domain/language_model.dart`) is all that Qirsh knows of one: ask and unload. `lib/core/litert_model.dart` is the only file that knows `flutter_edge_ai`. It loads at the first question, is unloaded once nothing waits, and has its log turned off, because it would write questions to the phone's log.

## Consequences

- It is slow: about 50 seconds a message and 70 a receipt on the test phone. Android lets work go on for about 3 minutes after the user leaves, and an iPhone about 30 seconds, so a read may be cut off and fall back to the rules.
- The model's file is not encrypted: it is public, and has nothing of the user in it. It is outside the database and marked to stay out of cloud backups, so no Backup has it.
- Hugging Face sees the phone's internet address when it downloads, as any website does. Nothing about the user is sent.
- From Android 14 the download runs without a time limit. Before that Android stops it every 9 minutes and it goes on from there.
- Pausing, losing the connection and leaving Qirsh keep what arrived. If the phone restarts or Android kills the download itself, it starts again from nothing: the package only notes where it was when it stops in order. What is left behind is in the model's folder, where the next download, the check and Delete clear it.
