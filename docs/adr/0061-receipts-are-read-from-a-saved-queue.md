# Receipts are read from a saved queue

**Status:** accepted (2026-12-23), for v2 (#153). It builds "Reading is a queued job" of ADR 0031, and settles what that left open. Where the two differ, this one is newer; 0031 stays as it is at the user's request.

## What is saved

One row per receipt in `reading_jobs`: the photo, where the read stands, and what was read when the user has to fill in the rest. The database is already encrypted, so the photo is too, and is never a file.

- The row's id is the id its Entry will have. The Entry and the row's "done" are saved together or not at all, so a read that starts again can't make a second Entry.
- What is being read right now, and its step, are not saved. An app that closes half-way leaves the row waiting, and the next start reads it from the beginning.
- A receipt whose read was started three times without an answer is given up as "unable to read it". Something that closes the app would otherwise close it at every start. Try again starts the count over.
- **It stays on this phone.** A Backup leaves the rows out, and the copy is vacuumed so the photos don't stay behind as free space. A Merge ignores them. Replace Import drops them, as it drops everything here.

## What comes of a read

- **An amount was read:** a Pending Expense, in the Trip of its day. No Account can be read for certain, so it starts on the default Cash Wallet of its currency. A day ahead of today is a misread, and today is used.
- **No amount, or it can't be saved** (no rate to convert it with, say): it stays in the Inbox as "Couldn't read all of it" and opens the Add form with what was read. A Pending Entry needs an amount, and Qirsh doesn't make one up.
- **Nothing:** "Sorry, unable to read it", with Try again and Type it instead.
- Each gives one notification, with no amount or shop in it. Tapping it opens the Entry, the filled-in form, or the Inbox.

The photo goes as soon as its Entry stops waiting: confirmed, discarded or replaced. It is checked at each change to the Entries, and at each start.

## What reads

The queue knows only `ReceiptReader`: a photo in, a draft out, and a call at each step. An OCR engine with rules, or a model, goes behind it (#71, #70). A reader must do its heavy work away from the main isolate.

**Only photos are queued.** A typed line and a Bank Message are read by rules at once (ADR 0052), so there is nothing to wait for. With the on-device model beta on, a Bank Message the rules can't settle waits here too, after the receipts (ADR 0063).

## After the user leaves Qirsh

- **Android:** a foreground service of type `shortService` with the notice "Reading your receipt". It only keeps Qirsh alive: the queue runs where it always does, not in an isolate of the service as ADR 0031 planned, so one piece of code writes the database. Android 14 and later end it after about 3 minutes. That is plenty for OCR, and it is the one type that needs no reason declared to Google Play. A slow model may not finish in it, and then starts again when Qirsh next opens; #70 has to weigh that.
- **Swiping Qirsh away from the recent apps ends the read**, and so does Back on Home on Android 11 and older: the queue lives in the app's own engine. The notice goes too, and the read starts again when Qirsh next opens. An engine that outlives the app waits until someone needs it.
- **iOS, not tested:** iOS's extra time, about 30 seconds. `BGContinuedProcessingTask` (iOS 26) waits for a Mac.

## Alternatives not taken

- **The photo as an encrypted file.** A second key and a second thing to delete, for photos that live a few days.
- **`dataSync` or `specialUse` services.** Longer, but each must be justified to Google Play, and reading a photo is neither a sync nor special.
- **Stopping the reader on Cancel.** The result is thrown away instead. The next receipt waits for it, a few seconds.
