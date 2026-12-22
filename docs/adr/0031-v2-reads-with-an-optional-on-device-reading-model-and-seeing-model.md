# v2 reads with an optional on-device Reading Model and Seeing Model

**Status:** accepted (2026-12-19, amended 2026-12-22), for v2. Nothing is built yet. Research: docs/research/0002-on-device-receipt-reading.md. It amends ADR 0021.

In v2 a small model runs **on the phone** and reads what the user types, dictates, imports or photographs. No receipt, line or name ever leaves the phone.

- **Two slots.** The **Reading Model** turns text into a draft Expense: typed quick entry, keyboard dictation, and the Inbox imports (share, `qirsh://import`, paste). The **Seeing Model** reads a receipt photo from the camera or the gallery, one receipt per photo. Both start as **Qwen3.5-0.8B** (Apache-2.0, reads images and text). A Seeing Model can only be set once a Reading Model is.
- **Optional, downloaded after install, picked from a list.** Settings has a list of models for each slot. Each shows its name, download size, a plain line on languages and its licence, with a note when the licence limits use (LiquidAI's LFM Open License allows commercial use only under US$10M a year; Gemma 3n uses Google's Gemma Terms). Any licence may be listed; the user decided that. A model too big for the phone's memory is greyed out. One model per slot is active; others can be deleted to free space. When both slots name the same model it is downloaded once and loaded once. Onboarding gets a skippable step offering the download.
- **No model, no reading.** Without a Reading Model there is no quick entry, voice or Inbox import, and no camera without a Seeing Model. The quick-entry bar becomes a one-line "Set up" card that opens the list. A share or a `qirsh://` link opens "Set up the model" and the text is not kept. The Add Expense form always works. This replaces the rule parser in v2; v1 keeps the rules (ADR 0021) until then.
- **The model only proposes.** What it reads fills the confirm screen or, for imports, a Pending Entry (ADR 0022 is unchanged). The user always confirms. Small models misread totals and take a subtotal for the total, and an import is untrusted.
- **One receipt, one Expense.** The total is the amount; the line items go into the Description (ADR 0027). The photo is deleted once the Expense is confirmed or discarded (below); attachments are not in v2.
- **A smart pipeline.** The screen asks one question: read this text, or read this photo. When the Seeing Model and the Reading Model are the same model and it takes images, the photo goes to it once and comes back as the draft. When they differ, the Seeing Model turns the photo into text and the Reading Model turns the text into the draft. This keeps any pair of models working, including a plain OCR engine (PaddleOCR, about 25 MB, reads Arabic and Thai) as a Seeing Model later.
- **The model fills fields; our code keeps the rules.** The model returns the amount as written and the currency, plus Account, Category, Tags, title and date hints, as JSON forced to a schema. Then the existing tested domain code applies Thousands Shorthand, the Number format (ADR 0030), Arabic-Indic digits and the user's Category rules. The model never does arithmetic.
- **What the model is told.** The prompt carries the names of the user's Accounts and the last 4 digits of their Debit Cards and Credit Cards, the Category names and the Tag names, so it can match `cash`, `4521` or `CIB` directly. Never balances or past Entries. The lists are read from the encrypted database each time the model is asked, so a new Category or card counts at once and nothing is kept in a second place (user, 2026-12-22). The schema allows only names on those lists, and our code still checks that each pick exists before it fills the form. They go in the prompt, not through a tool, because the runtime can't force a JSON schema and call tools in the same reply (ADR 0032), and the lists are short.
- **When it fails.** If the model read some fields, the form opens with them and a quiet note that it couldn't read all of it. If it read nothing, the user sees "Sorry, unable to read it" and nothing opens.
- **Download.** Plain HTTPS from Hugging Face, Wi-Fi only by default, started by the user. The app ships each model's address and SHA-256 and refuses a file that doesn't match. Hugging Face sees the phone's address once, never any data. This may move to another host later.
- **Updates.** The model list ships with the app. When an update lists a newer model, Qirsh offers it with its size and never downloads it by itself; the old one works until the user switches.
- **Memory.** A model loads when needed and unloads when the app goes to the background or after about a minute unused. When the slots hold different models, only one is in memory at a time.

## Reading is a queued job

Decided by the user on 2026-12-22. **The user never waits for a read.** They hand over a receipt photo or a text and carry on. The app puts it in a queue, reads it off the main isolate, and tells the user when it is done.

- **The result is a Pending Expense in the Inbox.** This changes the receipt path: it used to open the confirm screen straight away.
- **A notification says it is ready.** Tapping it opens that Pending Expense in the full Expense form, the same one as Add Expense, so anything read wrongly can be corrected before Confirm (ADR 0022 already gives Pending Entries the same edit screen).
- **One at a time, in order.** Two models never load together.
- **A read that finds nothing says so** in the same notification, and offers to try again or type it.
- **It shows in the Inbox straight away** (user, 2026-12-22, with the next three), as "Reading…" with a Cancel button. Cancelling deletes the photo too, as discarding does. This row is new in the Inbox and needs a design.
- **Partial results are kept.** If a later step fails, whatever was already read fills the form, and the rest is left empty and marked.
- **One job makes one Pending Expense, always.** Its id is fixed when the job is created, so a read that starts again updates the same Inbox item and never adds a second one.
- **Progress is shown as steps, not percentages** ("Finding the text", "Reading the total"). We do not know how long a read will take, so a percentage would be made up. Left out for now: a live screen that fills in field by field, and saving after every step.
- Bank Messages keep ADR 0033: no notification for each one, because the bank already sent one.

An isolate keeps the screen smooth but ends when the system closes the app. So the queue is stored in the encrypted database, not only in memory, and an unfinished read starts again when Qirsh next runs.

- **Android: a background service** (user, 2026-12-22). The read runs in a foreground service with its own isolate, so it goes on after the user leaves the app. Android makes it show a notice while it runs ("Reading your receipt"). It starts when the user hands something over, and stops when the queue is empty. The model stays loaded while the service works, so "unloads when the app goes to the background" above now means: when nothing is being read. From Android 14 the service must declare a type and none fits this work exactly, so the choice, and Play's view of it, are checked when the ticket is built. Some phone makers stop such services anyway; the saved queue covers that.
- **iOS: proposed, not tested** (docs/research/0004). An app still in the app switcher is normally suspended and gets no processor time. The read asks for iOS's extra time (about 30 seconds) and, on iOS 26 or later, runs as a `BGContinuedProcessingTask`, which shows progress and can be cancelled. If iOS or the user stops it, the saved queue carries on when Qirsh next opens. No silent audio, fake call or location trick: App Review rule 2.5.4 forbids it. To be tried on a real iPhone.
- **The photo is kept until the user decides** (user, 2026-12-22). It stays, encrypted, while the read waits and while the Pending Expense is in the Inbox, so the user can compare the two. Confirming or discarding deletes it. A discarded Entry brought back from Recently deleted comes back without its photo.

Still open, to settle before the ticket is built:

- **Typed lines.** Whether they are queued too, or read at once by rules, waits for the results of #68.
- **The Bill Split.** Proposed: the notification opens the split draft instead of the Expense form.

## Before any v2 ticket

A throwaway prototype runs the candidate models on a real mid-range Android phone with the user's own receipts (Egyptian Arabic, English, travel) and about 50 typed lines (`٨٥ قهوة كاش`, `150k pho cash`), and reports accuracy and time. No small model publishes receipt or Arabic results, so the default model is only confirmed after that.

Agreed on 2026-12-22 for the prototype (#68):

- **A test, not a feature.** It is a separate small app with its own application id and dummy screens, on a branch that is never merged. It never touches the installed Qirsh or its data. Only its report comes to `main`.
- **Every action is logged with the time it took**: loading, preparing the photo, first token, the whole reply, and memory.
- **The answer key is written first**, by reading each receipt and text ourselves, and the model's output is scored against it. The model never helps to write it.
- **The photo may be prepared before the model reads it**: cropped to the receipt, straightened, resized or compressed. The prototype measures whether that helps, against the untouched photo.
- **The user's real receipts and bank texts stay on their own computer and phone.** This repository is public. Whatever is committed uses invented names, numbers and codes; the report gives scores and never quotes them.

## Alternatives not taken

- **Keep the rule parser as a fallback without a model.** Rejected by the user: v2 reading is the model or nothing.
- **Let the model save the Expense directly.** Rejected: a misread total would be saved without anyone looking.
- **The phone's built-in models (Gemini Nano, Apple Foundation Models).** Skipped for now: neither covers Arabic, and both run only on recent phones.
- **Always OCR first, then the text model.** Two passes even when one model can do both, so slower for the default setup.
- **Keep the photo with the Entry.** It would need attachments in Backup and Merge; left for later.
