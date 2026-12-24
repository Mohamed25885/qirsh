# A Bill Split records only your share as spending, and Paybacks wait as Pending

**Status:** accepted (2026-12-19, amended 2026-12-22), for v2. The flow follows the e7sebly app the user showed (people, dishes, adjustments, share), but reads on the phone and keeps the user's own ledger right. Builds on ADRs 0016 (External), 0020 (whole minor units), 0022 (Pending), 0025 (foreign currency) and 0031 (Seeing Model).

## Working out the shares

- **People** are names the user keeps in Qirsh (picked with the phone's contact picker, which copies one name and needs no contacts permission). They travel with Backup and Merge. People split with recently come first; there are no saved groups yet.
- **Dishes** come from a receipt the Seeing Model read, or are typed. Every dish needs at least one person. A dish goes to its people equally, or by a percentage for each (a **Partial Split** that must reach 100%). Any line can be fixed, duplicated or deleted.
- **Adjustments:**
  - **Tax** and **Service**: percentages added in proportion to what each person ordered, with a switch for tax on service. Defaults are 14% tax and 12% service for EGP, 0% for other currencies.
  - **Discount** and **Tip**: in proportion to what each person ordered.
  - **Delivery**: an amount shared equally among the people picked for it.
  - **Deposit**: an amount one person already paid, credited to that person. It is not logged again here; it was logged when it was paid.
- **Shares always add up to the total**, in whole minor units; any remainder goes one minor unit at a time to the first people, like a Spread (ADR 0020).
- An unfinished Bill Split is kept as a draft until the user finishes or discards it.

## What is saved

The user says whether they are in the bill, and who paid.

- **Not in the bill:** nothing is saved. Qirsh only shows and shares each person's amount.
- **In it, someone else paid:** the user picks the Account they used to give their share, and their share is saved as an Expense from it. Nothing else is tracked.
- **In it, the user paid:** the user picks the Account they paid with, which is charged the whole bill. Only the user's own share is an **Expense**; the others' shares are a **Transfer to External**, each part tagged with its Person. So spending is never inflated by money that will come back.
  - For each other person the user picks the Account their money will come into (Omar: the Cash Wallet, Ahmed: CIB). Each becomes a **Payback**: a Pending Transfer from External into that Account, tagged with the Person, waiting in the Inbox. The user confirms it when the money really arrives; until then "Not yet" leaves it Pending. A Payback is never Income; like any money from External, it is shown apart.
  - Unconfirmed Paybacks follow the existing reminder for Pending Entries.
- **Currencies.** The Expense and the Transfers are converted into the paying Account's currency, as a foreign Expense is (amended 2026-12-22, ADR 0056). A Payback into an Account in another currency uses the Day's Rate, or a rate the user types (ADR 0025). During a Trip, the Expense is tagged to the Trip as usual.

## Built before the Seeing Model

Dishes can always be typed, so the shares (#83) and what is saved (#84) don't wait for a model. Only starting from a scanned receipt (#85) does.

## Where it starts, and People

- From a receipt's confirm screen ("Split this bill", dishes filled in), from a Split button on the Add Expense form, or from a standalone "Split a bill" when the user isn't in it.
- **From Add Expense**, a typed amount is what was paid, so it becomes one dish with no tax or service on top. The form stays underneath, and closes once that split is saved, so the bill is never counted twice.
- **People** shows each Person with their unconfirmed Paybacks and the total ("Omar · EGP 146 · 2 bills"). No netting across bills or groups.

## Sharing

The breakdown goes out as plain text through the phone's share sheet (WhatsApp or any app), the whole bill or one person's share. Nothing is sent by Qirsh itself (ADR 0002). The text is in the app's language, with a language button on each share.

- **The whole bill** has every dish with its price, the tax, service and other extras, the total, and what each of the others pays. When the user paid, their own share is left out: the message goes to those who owe. When someone else paid, it is in.
- **One person's share** has the dishes they had (with the percentage of a Partial Split) and what they pay.
- Arabic-Indic digits follow the phone's setting in an Arabic message only: an English one is for someone who may not read them.
- The words of a language the app isn't in are read straight from its translations file: `easy_localization` keeps only the app's own (ADR 0010).
- Sharing saves nothing and finishes nothing. It uses `share_plus`, which adds no permission.

## A receipt that is a little off (added 2026-12-24, #85)

Receipts round, so their dishes, tax and service may not come to the printed total. A gap of up to 1% of that total is allowed (the user's choice). It is a line of its own, "Rounding", shared in proportion to the dishes as tax is, so the split still comes to exactly what was printed. It is shown, never hidden in the tax: 1% of a big bill can be a cheap dish the scan missed. The user can remove it and add the dish. Over 1%, what the dishes don't explain is "Everything else", as before.

## Alternatives not taken

- **A receivable Account per person, or a new kind of leg.** External already means money that leaves or comes from outside without being spending or Income; tagging its legs with a Person gives the People view without a new ledger concept.
- **Save the whole bill as the user's Expense.** It would count other people's food as the user's spending.
- **Track who owes whom across bills with simplified debts (Splitwise style).** Later, if ever.
- **Send each person their share from Qirsh.** That needs a server and contact details; the share sheet does it with no data leaving through Qirsh.
