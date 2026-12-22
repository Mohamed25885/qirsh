# Design handoff: screens that have no design yet (2026-12-19)

Paste everything below the line to the designer agent.

---

You are designing screens for **Qirsh**, a local-first, end-to-end encrypted Flutter expense tracker for Android and iOS, with an everyday mode and a travel mode. It is used in English and Arabic (right-to-left). Its home market is Egypt (EGP).

## What already exists, and is the source of truth

- **Design canvas** (layout of record, approved look "D · Mix"): https://claude.ai/artifact/TZv1YkLoAu9WLwUqchtjKc. It has 37 boards, each drawn on **four pages: Dark · English (LTR), Light · English (LTR), Dark · Arabic (RTL), Light · Arabic (RTL)**. It includes a full component sheet (foundations, money and text, buttons and controls, fields and pickers, rows and cards, bars/sheets/charts, motion, delete buttons and dialogs, bottom sheets).
- **Theme and designs doc**: https://claude.ai/artifact/HvXA3VDbegcVziUWRX4qKY
- **Rules in the repo** (`Mohamed25885/qirsh`): `docs/design/theme.md` (colours, type, components, motion, copy, RTL), `GLOSSARY.md` (the words the UI must use), and the ADRs named below.

**Reuse the existing components. Do not restyle anything already approved.** If a screen needs something the component sheet doesn't have, draw it as a new component board and list it under "Theme additions" at the end.

## Rules you must follow (from theme.md)

- **Feel:** calm and minimal. Lots of space, one strong number per screen, quiet colours. Dark mode first; light must work equally well.
- **No red and no pink anywhere.** Over budget, errors and destructive actions are **amber** (amber-dark for text on light). Green is for good news only; green **text** on light surfaces uses green-dark #177A17.
- **Badges are primary blue, never amber.** Amber only means "over".
- **Never encourage spending.** Under budget shows "saved", never "you can spend more". Suggestions only ever say spend **less**. Home's per-day line is a cap: "Try not to spend over EGP 218 a day to stay within budget".
- **Destructive confirmations** use the amber ConfirmDialog or ConfirmSheet, never red.
- **Chip rows scroll sideways, never wrap.** Bottom sheets have a drag handle, a title and 28 top corners. A sheet offers choices about the screen below; a dialog only confirms.
- **Right-to-left:** every screen works in Arabic RTL and at text scale 1.3 with no overflow. Directional icons mirror; the number keypad keeps LTR order; the Daily Budget ring does not mirror.
- **Copy:** plain, short sentences, using GLOSSARY.md terms (Pending, Inbox, Cash Wallet, Payback and so on). Money looks like "EGP 1,250.00"; a converted figure is "≈ USD 25", rounded to whole units.

## Deliverable

- New boards on the same canvas, **each on all four pages**, titled like the existing ones with ticket numbers, for example "Set a Monthly Budget (#15)".
- For each screen, draw the main state plus the states listed (empty, error, partial and so on).
- At the end, a **"Theme additions"** board and a short list of any new component or rule, so it can be added to theme.md.
- **Do not design Goals.** The owner designs those themself. (Superseded 2026-12-22: Goals are designed, rows 23–29 of `docs/design/screens/`.)

---

## Part A: needed now (open v1 tickets)

### A1. Set a Monthly Budget and Category Limits (#15, ADR 0026)
Home already shows the budget bars; design where they are **set**.
- An optional Monthly Budget for Home Mode (one amount per calendar month, in the Default Currency).
- A list of optional Category Limits (monthly, per Category), **and Category Limits on a Tag** (e.g. "takeaway"). Add, edit and remove a limit.
- States: none set yet (empty), one limit over (amber bar), a limit being edited.

### A2. New Installment Plan (#11)
The canvas shows an existing plan ("Still owed" hero, True Cost card, Installments list); design **creating** one.
- Fields: a name, principal, the rate as quoted (e.g. 18%), the **rate type** (flat or reducing balance, a SegmentedControl), the period in months, the first due date, and the Account it's charged to. A 0% plan must look normal, not like an error.
- A live preview of each installment and the True Cost ("18% flat quoted → 31.7% a year") as the user types.
- States: incomplete form, invalid rate (amber error).

### A3. Backup passphrase (#18)
The Recovery Code screen and Replace Import warning exist; design:
- **First export:** set a Passphrase (twice), a plain strength hint, then on to the Recovery Code.
- **Change Passphrase:** current, new, repeat.
- **Wrong passphrase on import:** a clear refusal message.

### A4. Set and change the PIN (#17)
The App Lock screen exists (mark tile, 4 PIN dots, keypad, fingerprint key); design:
- Set a PIN: enter, then repeat; a mismatch message.
- Change PIN: current, new, repeat.
- Turning fingerprint on after setting the PIN.

### A5. Small additions to existing screens
- **Debit Card chips on Add Expense (#63):** picking a Bank Account shows its Debit Cards as optional chips ("••4521"); the Entry row's secondary line shows "••4521".
- **Currency sheet rows (#64):** each row "USD · $ · 1 USD = EGP 49.30"; an older rate is marked stale; a missing rate shows nothing.

---

## Part B: v2 (spec #67)

### B1. On-device models: Reading Model and Seeing Model (ADRs 0031, 0032; tickets #69, #70)
A small model downloaded after install reads typed lines, dictation, imports and receipt photos **on the phone**. Both slots start as Qwen3.5-0.8B.
- **Settings → model list**, two slots: Reading Model (text) and Seeing Model (receipts; available only once a Reading Model is set). Each model row shows its name, download size, a plain line on languages and its licence, with a note when the licence limits use. Rows that are too big for this phone are greyed out with "Needs more memory than this phone has". One active per slot; delete to free space.
- **Download states:** waiting for Wi-Fi, downloading with progress (pausable), checking, ready, failed (checksum mismatch, amber, retry), and "A better version is available · 640 MB".
- **The "Set up" card:** without a Reading Model, the quick-entry bar on Home and in Trip Mode becomes a one-line card, "Type, speak or scan with the on-device model · Set up".
- **Onboarding:** an extra skippable step offering the download (size shown, Wi-Fi only).
- **Shared text or link with no model:** a "Set up the model" screen; the text is not kept.

### B2. Reading a receipt (ADR 0031; ticket #71)
- A scan button that offers the camera or the gallery.
- A calm "Reading…" state.
- The **confirm screen**: the draft Expense with the total as the amount and the line items in the Description; every field editable; a "Split this bill" action (see B4).
- A **partial read:** the form opens with what was read and a quiet note, "Couldn't read all of it".
- **Nothing read:** "Sorry, unable to read it".

### B3. Bank Messages (ADR 0033; tickets #78–#81)
- **Settings → Bank Messages (Android):** a switch for reading SMS (asks for the permission) and a switch for banking-app notifications (opens Android's notification access). Both need a Reading Model.
- **Watched Senders picker:** optional. Pick SMS senders ("CIB", "NBE") and apps. With none picked, Qirsh checks every message for money first.
- **iOS guided setup:** a step-by-step screen that walks the user through making a Shortcuts "Message" automation for their bank's sender, ending in the "Import to Qirsh" action.
- **Inbox: Possible Duplicate:** a Pending Entry flagged "Looks like a duplicate", with a **Drop** action. Never merged automatically.

### B4. Bill Split (ADR 0034; tickets #83–#85)
Splitting a shared bill, like the e7sebly app but on the phone and inside the user's money.
- **People:** "Include myself" switch, add people (typed or from the phone's contact picker), recent people first.
- **Dishes:** filled from a scanned receipt or typed: name, price, "Who ate this?" person chips. A **Partial Split** sheet per dish: tick people, a percentage each, "100% left to assign", "Split equally". Duplicate and delete per dish.
- **Adjustments:** Tax and Service (percentages; EGP defaults 14% and 12%; a "tax on service" switch), Discount, Tip, Delivery (shared among picked people), Deposit ("Who paid the deposit?").
- **Who paid:**
  - The user isn't in the bill: show each person's amount and Share only.
  - Someone else paid: "Which Account did you use to pay your share?"
  - The user paid: "Which Account did you pay with?", then for each person "Where will their money come in?" (Cash Wallet, CIB, …).
- **Result and share:** each person's amount (shares always add up to the total), Share the whole bill or one person's share as plain text, with a **language button** (the app's language by default).
- **Paybacks in the Inbox:** "Omar · EGP 146 · Cash" as a Pending row with a Confirm action when the money arrives.
- **People view:** each Person, their unpaid Paybacks and the total ("Omar · EGP 146 · 2 bills").
- **Draft:** "Continue splitting" or "Start over" for an unfinished bill.
