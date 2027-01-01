# Qirsh

A personal money tracker for everyday life and for travel. It records where money comes from, where it goes, and which days the spending actually covers.

## Accounts

**Account**:
A place money is held or owed, with a balance. It is one of these: Bank Account, Credit Card, or Cash Wallet.
_Avoid_: Source, wallet (unless you mean a Cash Wallet)

**Bank Account**:
An Account held at a bank. Debit Cards may be attached to it.

**Debit Card**:
A card that draws from a Bank Account. It is identified only by a name and the last 4 digits of its number. It is not an Account.

**Debit Card on an Entry**:
An Expense paid from a Bank Account may say which of its Debit Cards was used (`entries.debit_card_id`, optional). It is a detail only: the money still leaves the Bank Account and the Legs are unchanged (ADR 0005). Picking another Account clears it. Duplicate keeps it (if the card still exists). The Entry row's second line ends with it as "••1234", always left to right. A Debit Card that was deleted leaves its Entries readable: the row shows no card and Edit shows none selected (the stale id is dropped on the next save). Only an Expense has one: a Refund goes back into an Account, and the card it was first paid with is not asked again. Quick entry, Pending Entries and Recurring Rules set none. Backup, Merge and sync must carry `debit_card_id` once that code exists.

**Credit Card**:
An Account that represents borrowed money. It has a limit, a Statement Day and a Due Day, and may keep the last 4 digits of its number. Its balance is what is owed. It starts owing nothing unless the user says "I already owe on it", which sets the amount as its Opening Balance, below zero.

**Opening Balance**:
What a Bank Account or Cash Wallet (or, below zero, a Credit Card that already owes) held when the user started tracking it. It counts toward the balance but is not an Entry, so it is never spending or Income. It can be below zero for a Bank Account (an overdraft).
_Avoid_: Initial deposit, starting amount

**Owed**:
How a Credit Card's balance is shown when it is below zero: the amount, then "owed". The balance itself is negative (ADR 0015).
_Avoid_: Debt, outstanding

**Statement Day**:
The day of the month a Credit Card's billing cycle closes. Day 29 to 31 means the last day of a shorter month (ADR 0023).

**Due Day**:
The day of the month by which a Credit Card's owed amount should be paid. Day 29 to 31 means the last day of a shorter month (ADR 0023).

**Account Chooser**:
The "What are you adding?" screen the Accounts tab's Add Account opens: three large cards (Bank Account, Credit Card, Cash Wallet) and a note that Qirsh never connects to the bank. Bank Account and Credit Card open their form; Cash Wallet opens the New Cash Wallet sheet, where the user picks a currency, an optional title, whether it is the default, and an optional Opening Balance (ADR 0036).

**Card Preview**:
The navy card at the top of the Bank Account and Credit Card forms. It shows the name, the number line (the last 4 of a Credit Card, or the Opening Balance of a Bank Account), and the limit and Due Day or the Debit Card count, and it changes as the user types.

**Cash Wallet**:
An Account holding physical cash in exactly one currency. A currency may have several, each with an optional title (an untitled wallet reads "Cash"); one of them is its **Default Cash Wallet**. The first wallet of a currency is created automatically the first time it is used, and the user can add more. A wallet after the first in its currency needs a title. The currency can't change after creating. A wallet that holds money is deleted by moving its balance to another Cash Wallet or Bank Account first (ADR 0036). Like any deleted Account, it comes back when a later change to an Entry leaves money in it (ADR 0015).
_Avoid_: Wallet for anything that isn't cash

**Default Cash Wallet**:
The one Cash Wallet of its currency that `cash` quick entry, a new Entry in that currency and the Default Currency change use. There is exactly one per currency and its flag is synced. Deleting it makes another wallet of that currency the default (the stable-id one if it is still live, otherwise the oldest); if none remains, the next use creates one. The auto-created wallet for a currency keeps the stable id `cash-wallet/<currency>`; an extra wallet the user adds gets a random id. On Merge, if two wallets of a currency are marked default, the newer HLC stamp wins and the other is cleared (ADR 0036).
_Avoid_: Main wallet, primary wallet

**External**:
The single built-in party for money that comes from, or goes to, somewhere Qirsh doesn't track. It has no balance, and money arriving from it is not Income.
_Avoid_: Other account, outside source

## Entries

**Spent this month**:
Home's big figure: the confirmed money that went out this calendar month, in the Default Currency, net of Refunds, and never below zero. Pending Entries are not counted. Entries with no rate are left out and said so under it.

**Entry**:
Anything recorded that moves money or describes a movement of money: an Expense, Income, Refund, Transfer or Installment.
_Avoid_: Transaction, record

**Title**:
What an Entry is called: required, and what its row shows in every list. Qirsh gives an Entry it creates itself a default Title so nothing is blocked: quick entry and imports use the typed words without the amount, currency, Account and date (else the Category's name), a Recurring occurrence uses its rule's name, and an Exchange and its Fee use their kind. A Title is a synced field of the Entry (ADR 0027).
_Avoid_: Name, label, note

**Description**:
An Entry's optional longer note, several lines, shown on its edit screen and matched by search. Synced with the Entry (ADR 0027).
_Avoid_: Memo, comment

**Expense**:
Money spent on something. It has a Paid Date, which is when money left the Account, and a Coverage, which is the days the spending is for.
_Avoid_: Purchase, spending item

**Income**:
Money earned, such as salary, freelance work or a gift. It raises an Account's balance and counts as earnings.
_Avoid_: Deposit, inflow

**Refund**:
Money given back for spending. It raises an Account's balance and reduces spending: the linked Expense's if there is one, otherwise the chosen Category's. A Refund is never Income.
_Avoid_: Payback, reimbursement, income

**Transfer**:
Money moved between two Accounts, or between an Account and External. It is neither spending nor Income.
_Avoid_: Move, internal transaction

**Card Payment**:
A Transfer that reduces what a Credit Card owes. It may be partial, early or full, and may come from any Account or from External. In the app it is a Transfer whose destination is a Credit Card (ADR 0016).
_Avoid_: Settlement, paying the card off (as a type name)

**Money in**:
Home's total of Income. A Refund and an External inflow are never in it.

**Money out**:
Home's total of spending: Expenses less Refunds. A Transfer or Card Payment is never in it.

**External inflow**:
Money that arrived from External, by Transfer or Card Payment. Home shows it as its own line, never as Income.

**Exchange**:
A Transfer between two currencies, with a sent amount and a received amount, and the Implied rate between them. An ATM withdrawal abroad is an Exchange. It is its own Entry type, and is never spending or Income.
_Avoid_: Conversion

**Fee**:
An Expense charged for moving money, such as an ATM or bank fee, in the Category Fees. It is recorded separately from the Exchange it came with, paid from the sending Account.

**Paid Date**:
The calendar day money actually left or entered an Account, in the time zone where it happened.

**Local Time**:
The optional time of day an Entry happened, together with the time zone it happened in.
_Avoid_: Timestamp (that's the record's sync stamp)

**Leg**:
One part of an Entry that changes one Account's balance: the Account, a signed amount and its currency. An Expense has one Leg, and a Transfer has two. An Account's balance is the sum of its Legs.
_Avoid_: Split, line, posting

**Coverage**:
The days an Expense is for, counted in Nights or in Days. A single-day Expense covers only its Paid Date.
_Avoid_: Duration, period

**Nights**:
A way of counting Coverage that excludes the end date. A stay from 2 to 6 December covers 4 nights. It is the default for the Lodging Category (ADR 0020).

**Days**:
A way of counting Coverage that includes the end date. A tour from 2 to 6 December covers 5 days. It is the default for every Category but Lodging (ADR 0020).

**Spread**:
An Expense's amount divided over the days its Coverage covers, in whole minor units. Each day gets the same share, and the remainder goes one minor unit at a time to the first days, so the shares add up to the amount exactly (ADR 0020). The Account balance is not spread: it takes the full amount on the Paid Date.
_Avoid_: Split, allocation

**Quick entry**:
Typing one line such as `150k pho cash`, which the parser reads into an Expense. In the bar at the bottom of Home the user confirms it before it is saved, so it is Confirmed at once, never Pending (ADR 0021). Typed without opening Qirsh, from Android's Quick Settings, the menu of Qirsh's icon, text selected in another app (Android), or "Add to Qirsh" on an iPhone, it becomes a Pending Entry, and a line that can't be read is kept in the Inbox, under "To check", for the user to finish (ADR 0067).
_Avoid_: Quick add, smart entry

**Parser**:
The code that reads a quick-entry line, using fixed rules, not a model. In v2 the Reading Model replaces it (ADR 0031). It never guesses at a line it can't read clearly (ADR 0021).

**Category rule**:
A remembered correction: a keyword and the Category the user chose for it. Quick entry suggests that Category the next time the keyword appears, before the built-in words (ADR 0021).

**Pending**:
The state of an Entry that Qirsh created automatically, or imported, and that the user hasn't confirmed yet. It doesn't count toward balances, totals or budgets, and is shown only in the Inbox, as a projected amount (ADR 0022).
_Avoid_: Draft, unconfirmed, soft-saved

**Confirmed**:
The state of an Entry the user has accepted. Only Confirmed Entries count.

**Inbox**:
Where Pending Entries wait for the user to confirm them, edit them or discard them, once their Paid Date has come (one an edit of its Recurring Rule moved ahead waits until its day, ADR 0023). Its badge is the number of Pending Entries in it. Review Items wait here too, under "To check", and Reading Jobs under "Receipts". Nothing in it confirms or expires by itself (ADR 0022).

**Import**:
Turning text from outside Qirsh into a Pending Entry. A typed line is read by the parser, a Bank Message by its own rules (ADR 0058). Besides SMS there are two ways in: sharing text to Qirsh, and opening a `qirsh://import?text=...` link. Imported text is untrusted: it is length-capped, and a typed line that can't be read clearly saves nothing (ADR 0022), unless the user typed it outside Qirsh, which is kept (ADR 0067). An unclear Bank Message becomes a Review Item.
_Avoid_: Share import (that is one way in), sync

**Recurring Rule**:
A schedule that creates a Pending Expense or Income on each occurrence, with a reminder before it. It repeats every N days, weeks, months or years, counted from its start day, and clamps to a short month's last day. Its amount is either fixed or estimated. Salary is a Recurring Rule for Income. Tapping one in the list edits it, every field included. It is never tagged to a Trip (ADR 0023).
_Avoid_: Subscription (that is one use of a Recurring Rule), repeating transaction

**Occurrence**:
One date on which a Recurring Rule is due. Each one that has come round becomes one Pending Entry, with an id fixed by the rule and the date, so it is made once. A rule makes at most one a Period. Editing the rule never changes a Confirmed one; a Pending one takes the new values and keeps its id, and one in the current Period or later moves to the new date in its Period (ADR 0023).

**Period**:
The stretch of time a Recurring Rule makes at most one Occurrence in: a calendar day, ISO week (Monday to Sunday), calendar month or calendar year by its unit, or N of them for "every N", counted from its start day. Any Entry the rule made counts for its Period, whether confirmed, Pending or discarded. A discarded one can be restored only while no other Entry of the rule is live in its Period. An edited rule makes nothing for a Period before the edit (ADR 0023).

**Estimated amount**:
An amount that is a guess, such as an electricity bill. A Pending Entry made from it can't be confirmed until the user enters the real amount (ADR 0023).
_Avoid_: Variable amount

**Upcoming**:
The section of Home listing the next Occurrences and the next Due Day of a Credit Card that still owes something.

**Reminder**:
A local notification scheduled on the phone, never sent from a server. There are four kinds: before a Recurring Rule's Occurrence, before a Credit Card's Due Day while it owes anything, about anything waiting in the Inbox (an **Inbox Reminder**: at 9 pm and 11 am, twice at most until something new comes, ADR 0067), and about a Goal: at the start of its week or month, or as a Progress note (ADR 0054).
_Avoid_: Alert, push notification

**Progress note**:
A Goal by a date's Reminder: one calm, true line about it, at most once a week and in the daytime. Each Goal has a switch for its Reminders (ADR 0054).
_Avoid_: Nudge, motivational message

**Reminder scheduler**:
The one interface through which Qirsh asks the phone to show Reminders. Tests use a fake one (ADR 0024).

**Installment Plan**:
A purchase repaid in scheduled Installments. It has a name, a principal, a quoted rate (0 to 400%), a financing method and a rate basis, a period in months, a **Start date**, a first due date and the Account it is charged to, whose currency is the plan's. Its schedule is worked out from those terms, never stored: a flat rate charges interest on the whole principal for the whole period, a reducing rate only on what is still owed; 0% is an ordinary plan. Due dates are monthly from the first, clamping to a short month's last day. Deleting a plan discards its Pending Installments and keeps the payments already made (ADR 0038).
_Avoid_: Loan, financing

**Financing method**:
How an Installment Plan's cost is charged (ADR 0038): **flat** (interest on the whole principal for the whole period), **reducing** (interest only on what is still owed), **upfront commission** (a commission charged once and separately, never spread across the principal installments) or **financed commission** (a commission added to the financed balance and distributed across the installments). Flat and reducing keep the names the old rate type used.
_Avoid_: Rate type (the old name)

**Rate basis**:
What an Installment Plan's quoted rate is quoted against (ADR 0038): **annual** (18% a year), **monthly** (1.5% a month) or **one-time** (a single charge). A plan saved before rate bases existed is annual. A commission method's rate is always a one-time fraction of the principal, whatever the basis says.

**Commission**:
A charge a provider takes for financing a purchase, a fraction of the principal, separate from interest (ADR 0038). With the **upfront commission** method it is charged once on top of the principal installments and is never spread across them; with **financed commission** it sits inside the financed balance. It is not interest, and it is not the Exchange **Fee**.

**Installment**:
One scheduled repayment of an Installment Plan, due a month apart. Each becomes a Pending `installment` Entry on its due date, with the fixed id `stableId('installment/<plan id>/<index>')`, and is made once while something is still owed on it. It is spending (money out), has no Category, and is paid in part or in full from any Account in the plan's currency or from External. A partial payment leaves the same Pending Entry in the Inbox, rewritten to what is left; a payment from External moves no Account, so it has no Entry. Deleting a payment Entry stops it counting and brings the Installment back to owed (ADR 0038).
_Avoid_: Instalment, EMI, payment plan

**True Cost**:
The real annual cost of an Installment Plan, in two figures (ADR 0038). The **nominal** annual cost is twelve times the monthly rate at which the Installments' present value equals the principal, to one decimal of a percent; it is the headline. The **effective** annual cost is the same monthly rate compounded over twelve months, (1 + r)¹² − 1, shown alongside whenever the two differ. Both come from the plan's dated cash flows: the purchase at the purchase date, each repayment one month apart, or, under the NBE preset, in the calendar month it is really due, counted from the request month. 18% flat over 12 months is 31.7% a year nominal and 36.8% effective; a reducing plan's nominal True Cost is its quoted rate; a 0% plan is 0%. It is never capped.
_Arabic_: التكلفة الحقيقية

**Owed on an Installment Plan**:
What is left on each Installment, plus what is left on the plan's commission and fees, each counted once and never below zero (ADR 0041), with how many Installments are not paid in full. It counts as part of what the user owes, shown under a Credit Card when the plan is charged to one (ADR 0038).

**Purchase currency** / **Repayment currency**:
The currency an Installment Plan's purchase was made in, and the currency it is repaid in (ADR 0039). They are the same for a same-currency plan. For a cross-currency plan the purchase amount is stored in the **Purchase currency** and the repayment principal in the **Repayment currency** (the charged Account's), and the schedule is always worked out in the Repayment currency.

**Exchange-rate snapshot**:
The rate a cross-currency Installment Plan was made at, kept exactly and never re-derived (ADR 0039): the rate, its source kind (a typed rate is `manual`), its effective date and its recorded date. It is immutable, so a historical plan never changes because the market moved, and opening or recalculating a plan never fetches or re-derives the rate. It is not an Entry's Day's Rate.
_Avoid_: Live rate, current rate

**Payment obligation**:
One charge a plan puts on its charged Account, with its own **posting date** (the day it is charged) and **payment due date** (ADR 0040). A plan makes one per principal Installment, plus its commission. A charge being **calculated**, **posted**, **payable** and **paid** are four different things: an obligation is calculated when the plan is saved, posted on its posting date, payable on its due date, and paid when a payment covers it. It carries its own grace days and its payment records, and never stores a status.
_Avoid_: Due item, invoice, bill

**Payment status**:
How a **Payment obligation** stands, **derived** from its dates, its payments and an injected "today" (ADR 0040), never stored: **Scheduled** (before it posts), **Posted** (posted, not yet due), **Due** (payable, through its grace), **Overdue** (past its adjusted due date and unpaid), **Paid** (the payments cover it) or **Cancelled**.

**Grace**:
The extra days after a **Payment obligation**'s policy due date before it becomes Overdue (ADR 0040). Grace **shifts** the due date — `effectiveDueDate = policyDueDate + graceDays` — it is not a tolerance window, and the principal's grace and the commission's are independent.

**Financial event**:
One dated step in a **Payment obligation**'s life (ADR 0040): created, posted, due, paid or cancelled. Derived from the obligation's own dates, never stored.

**Payment timing**:
When a charge falls relative to a plan (ADR 0040): **Upfront**, **first payment**, **recurring** (every period, per its Recurrence) or **final payment**. Stored on a fee from ticket #103.

**Plan charges**:
A plan's commission and its Fees together: every **Payment obligation** beside the principal Installments (ADR 0041).
_Avoid_: charge (on its own)

**Fee** (a plan charge):
A charge a plan adds beside its principal Installments (ADR 0041): a kind (`commission`, `processing`, `admin`, `insurance`, `other`), an amount, a **Payment timing** and — when recurring — a **Recurrence**. Each occurrence makes its own **Payment obligation**. It is **not** interest and is **never** spread across the principal Installments, and it is not the Exchange **Fee**: this one is a plan charge.
_Avoid_: Interest, charge (on its own)

**Fee projection**:
The Pending `expense` posting a fee occurrence (or the plan's own commission) makes on the charged Account (ADR 0022, 0041): it shows in the Inbox as projected and counts toward nothing, under the fixed id `installment-fee/<fee id>/<occurrence>` (`installment-fee/commission/<plan id>` for the plan's own commission). It carries a Leg so confirming it knows the Account, but a Pending Leg is never summed. Paying it from an Account discards it and records a Confirmed Fees `expense` titled `"<plan> · <fee label>"`; a partial payment rewrites it to the remainder. Confirming it in the Inbox is a payment too: the projection's own Entry becomes the Confirmed expense, and the fee payment follows that Entry through edit, delete and restore.
_Avoid_: Schedule

**Start date** (of an Installment Plan):
The day the plan began: today, or an earlier day when the user adds an older plan. Its commission is charged on that day and a purchase in another currency takes that day's rate. No payment toward the plan is from before it (ADR 0050).
_Avoid_: Creation date

**Paid on**:
What a plan's payment calls its Paid Date: the day the money really left. It is suggested, a commission's as the plan's Start date, a waiting charge's as the day it was due (on a Credit Card, the day it went on the card) and any other as today, and the user can change it (ADR 0050).

**Schedule policy**:
A plan's stored rule for how it posts and when it falls due (ADR 0040): its kind (`simple` or the NBE preset), its request date and its grace days. It is **data**, so a provider's shape is a preset, never an engine branch. The **NBE preset**: an 8.45% commission posted in the request month and due the card's due day the following month; the first principal Installment posted on the 1st of the month following the request month, each due the card's due day the month after its posting.

**Category**:
What an Expense was for. Each Expense has exactly one. The built-in ones are named by the translations until the user renames them; the user can add their own, which have a name of their own. Every Category, built-in ones too, can be renamed, recoloured, given another icon, reordered and deleted, and keeps its id (ADR 0018). The order is the order of the grid on Add Expense.

**Tag**:
A free label for context that cuts across Categories, such as `work` or `reimbursable`. An Entry can have any number. A Tag has a name and a colour, never an icon, and can be renamed, recoloured, reordered and deleted. Deleting one takes it off its Entries, which stay. Two phones that each add the same name get two Tags until the user merges them (ADR 0018).

**Suggested Tags**:
The up to 4 Tags shown under the TAGS section of an Expense, the ones most often used on confirmed, live Entries of the picked Category and not yet picked. Pending and deleted Entries count for nothing. They follow the Category when it changes.

**TagSheet**:
The bottom sheet opened by "+ Add" or "All Tags" on an Expense: search, "Create “…”" with a choice of 4 colours when the text is not yet a Tag, and every Tag with its Entry count and a checkbox. A Tag made there gets a random id and the chosen colour (ADR 0018). Replaces the old Tag picker.

**Merge Tags**:
Moving every Entry of one Tag onto another with the same name and deleting the first, offered by a banner on the Tags screen. Not the same as **Merge** of two phones' data (ADR 0018).

**Colour swatch**:
One of the 12 soft colours a Category or Tag can have: blues, teals, greens and ambers, never red or pink. The colour is stored on the record and synced.

**Category icon**:
One of a fixed set of 24 icons a Category can have, stored by its key. Tags have no icon.

**Sort order**:
The place of a Category or Tag in the user's own order, set by dragging. It is a synced field, so each change stamps a new HLC.

**Move and delete**:
How a Category is deleted: its Entries first move to the Category the user picks (Other is preselected), and its Category Limit is removed with it. No Entry is ever left without a Category (ADR 0018).

**Recently deleted**:
Where an Entry waits for 30 days after being deleted, and can be restored. After that it is purged: only a bare Delete Marker is left (ADR 0019).
_Avoid_: Trash, bin, archive

**Number format**:
The Device preference for how numbers are written: **Default** (each currency its own way: `1,000.50` for most, `1.000,50` for EUR, IDR, VND, TRY, BRL, ARS, CLP, COP and DKK), **1,000.50** (that style for every currency) or **1.000,50** (that style for every currency). It decides what is shown, what a money field groups as you type, and how typed text is read, in the style of the money's own currency, so `1.000` is one thousand in EUR under Default but not in EGP. The Arabic `٫` and `٬` always work (ADR 0030).
_Avoid_: Locale, separators

**Days left**:
The whole days before an Entry in **Recently deleted** is deleted for good: 30 days from its Delete Marker, counted down. Each row says it ("Deleted for good in 23 days", "in 1 day", and "today" in the last 24 hours).

**Undo**:
The button on the snackbar that follows deleting an Entry: "Entry deleted · in Recently deleted for 30 days", 5 seconds, and Undo restores it (ADR 0019). Entries are deleted at once, with no question first.

**Ask first**:
How an Account, Debit Card or Recurring Rule is deleted: a Confirm dialog with a question as its title, a line saying what happens to what is left (an Account says how many Entries stay), then Cancel and an amber Delete. A Category, a Tag and a change of Default Currency ask first in a ConfirmSheet instead.

**Blocked dialog**:
What an Account that still holds money shows instead of the Confirm dialog ("Settle CIB first"): a Move money button that opens a Transfer from that Account, and OK. It has no Delete button.

**Bottom sheet**:
A panel that slides up for a choice about the screen below, never to confirm alone: radius-28 top corners, a drag handle, a title, and dragging down closes it. Every one is a QirshSheet. A dialog is for confirming.

**Action sheet**:
What a long-press on an Entry row opens: Edit, Duplicate, Move to Trip, then a divider and Delete in amber, last. Move to Trip is disabled until there is a Trip.

**Duplicate**:
An Action sheet row that copies an Entry as a new one paid today: a new id and stamp, and the same title, description, type, amount, Category, Tags, Accounts and Coverage. Nothing else is copied: a Refund's link to its Expense is dropped (it becomes a plain Refund under the same Category), and Pending, Estimated and Recurring Rule marks do not carry over. A foreign Entry gets today's Day's Rate; an Exchange keeps its own implied rate. The new Entry glows in the list like any new Entry.

**Picker sheet**:
A bottom sheet for a short single choice (a language, a filter, "Remind me"): round radio rows with the current one filled. Picking closes it.

**Swipe to delete**:
Swiping a row toward the start (left in English, right in Arabic) over an amber background with a bin. On an Entry it deletes with Undo; on a Recurring Rule it asks first.

## Currency

**Default Currency**:
The currency the user thinks in. Totals are reported in it. The user can change it in Settings: they pick the new currency first, then Qirsh says totals switch to it and old Entries keep their stored rate. Changing it makes sure that currency has its Default Cash Wallet, creating it if missing (the old wallet stays), and clears the Display Currency if that was the new one, as the two must differ. The settings record is written once, with one HLC stamp (ADR 0011).

**Older rate (in the CurrencySheet)**:
A cached rate whose day is not today. The CurrencySheet shows each currency's newest cached rate against the Default Currency, never fetches, and marks an older one with a clock and "from 15 Dec". "Today" is the phone's calendar day; the 6-hour freshness window of ADR 0017 belongs to fetching and doesn't apply to a list that never fetches. A currency with no cached rate shows no rate line and is still pickable.

**Daily rates**:
The Default Currency's latest rates against every currency, fetched in one request once a day when Qirsh is opened or comes back, and cached for the CurrencySheet (#180). They read "1 EGP = 0.0185 USD", so the sheet turns them round to show "1 USD = EGP 53.96". That turned-round rate is only shown: it is never an Entry's Day's Rate (ADR 0017).

**Location-Based Currency**:
Pre-selecting the currency of the country the phone is in when the user adds an Expense (ADR 0012). A Money setting, synced; it can be turned off.
_Avoid_: Auto currency, GPS currency

**Money setting**:
A setting that describes the user's data, such as the Default Currency, the Display Currency and Location-Based Currency. It lives in the synced settings record and travels with a Backup and a Merge (ADR 0011).
_Avoid_: Synced preference

**Device preference**:
A setting that describes one phone: language, digits, theme (System, Dark or Light), Reminders on or off, each Inbox Reminder's time and switch, the upcoming Trip's card on Home on or off, reading bank SMS and banking apps' notifications on or off, the Watched Senders, the On-device Model on or off, downloading it on Wi-Fi only, and App Lock. It stays on that phone and never enters the database (ADR 0011).
_Avoid_: Local setting

**Settings screen**:
Opened from the gear in Home's app bar. Groups: Money settings, Manage (Categories, Tags, Recurring Rules), This phone (Device preferences), Security and backup (App Lock and Backup, both on the Security screen) and About (version and licences).

**Display Currency**:
An optional second currency whose equivalent is shown next to totals. It must differ from the Default Currency, so Settings leaves the Default Currency out of its picker, and a Display Currency that equals a newly chosen Default Currency is cleared.
_Avoid_: Backed currency, secondary currency

**Display Currency line**:
The "≈" line under a total: its equivalent in the Display Currency at the latest rate, in whole units, rounded half away from zero. It is an equivalent, not a figure to add up. A negative equivalent is said in words ("≈ USD 20 below zero"), never with a minus sign.

**Original amount**:
What was really paid when an Expense, an Installment or a plan fee is in another currency than the Account that paid it, such as USD 20 on an EGP Credit Card. The Entry keeps it with the rate used; the Account's Leg is the converted amount (ADR 0025).
_Arabic_: المبلغ الأصلي
_Avoid_: Foreign amount (that can also mean an Entry in a foreign Account's own currency)

**Foreign transaction fee**:
What a bank adds for paying in another currency than the Account's. Optional, in the Account's currency, and saved as its own Expense in Fees beside the spend, or, for the purchase of an Installment Plan, as an upfront fee of the plan (ADR 0025).
_Arabic_: رسوم المعاملة الأجنبية

**Day's Rate**:
The exchange rate on an Entry's Paid Date. It is filled in automatically and the user can override it. The Entry keeps it as an exact decimal and converts with it, so the converted value never changes later (ADR 0017).
_Avoid_: Current rate, today's rate

**Stale rate**:
A rate for another day than the one wanted, used because no rate source could be reached. It is marked as such, and the user can type a rate instead.
_Avoid_: Old rate, fallback rate

**Rate source**:
Where rates are fetched from: fawazahmed0/exchange-api first, then Frankfurter. Fetched rates are cached on the phone.

**Implied rate**:
The rate an Exchange worked out to: what was received over what was sent.

**Thousands Shorthand**:
A per-currency setting under which a bare number typed in quick entry means thousands, so `150` means 150,000. A number of 10,000 or more is taken as typed, and one with `k` or `m` is never multiplied twice. It is on for VND and IDR (ADR 0021).

## Trips

**Trip**:
A journey with a first day, a **Trip Budget**, a typed **Daily Budget** or both, and the currencies used along the way. It may have no last day: then it goes on until the user ends it, and it needs a Daily Budget (ADR 0049). Only one Trip is active at a time: two never share a day. What the user adds by hand on its days joins it; what a Recurring Rule or an Installment Plan makes does not (ADR 0045).
_Avoid_: Travel mode (that is the screen, not the thing)

**Trip Mode**:
The home screen shown while a Trip is active. Home-life Entries don't appear on it. Its Home button shows Home Mode until the app is next started; pausing Trip Mode shows Home Mode until the user goes back (ADR 0046).

**Home Mode**:
The everyday view of all Accounts, budgets and Entries outside a Trip.

**Trip Budget**:
The total a Trip may cost, in any currency. Optional when the user types a Daily Budget.

**Pre-trip Expense**:
An Expense tagged to a Trip but paid before the Trip starts, such as flights. It counts toward the Trip total but not toward the Daily Pool.

**One-off**:
A large Expense during a Trip that counts toward the Trip total but not toward the Daily Pool, such as a tour or a domestic flight.

**Daily Pool**:
The Trip Budget minus Pre-trip Expenses and One-offs. It is the part spread across the Trip's days. Without a Trip Budget there is none.
_Arabic_: رصيد الأيام

**Daily Budget**:
What a day of the Trip may cost, day-to-day spending only. The user types it, or it is worked out: the Daily Pool divided evenly across the Trip's days, zero once the pool is used up before them (ADR 0049). It is fixed for the whole Trip: day-to-day spending never moves it. Its ring fills clockwise in every language; it does not mirror in Arabic (decided 2026-12-13).

**Catch-up**:
A suggested lower daily spend that brings an over-budget Trip back on track within the days left, or fewer that the user picks; on a Trip with no last day, within 3, 7 or 14 days. When a Trip is under budget there is no Catch-up: the difference is shown as saved, never as permission to spend more.

**Write-off**:
A One-off Expense that zeroes a Cash Wallet's leftover at the end of a Trip, so the Trip total reflects money that won't come back. It is offered with Convert (an Exchange back) and Keep.
_Arabic_: شطب

## Budgets

**Monthly Budget**:
An optional limit, in the Default Currency, on all confirmed spending in Home Mode for one calendar month (by Paid Date). Each calendar month has its own amount; Pending Expenses are shown striped and projected, never counted as spent. Home's per-day line is worded as a cap, never as permission to spend: "Try not to spend over EGP 218 a day to stay within budget" (decided 2026-12-13; ADR 0037).
_Arabic_: الميزانية الشهرية

**Category Limit**:
An optional monthly limit, in the Default Currency, on one Category's confirmed spending. Refunds lower the Category's figure, and a Refund linked to an Expense lowers that Expense's Category. Over the Limit is amber; deleting the Category removes its Limit (ADR 0037).
_Arabic_: حد الفئة

**Tag Limit**:
An optional monthly limit, in the Default Currency, on the confirmed spending of the Entries that carry one Tag (e.g. "takeaway" inside Food), whatever their Category. It shows the same bar as a Category Limit and turns amber when over; deleting the Tag removes its Limit (decided 2026-12-13; ADR 0037).
_Arabic_: حد الوسم

## Goals (v2, ADR 0026)

**Goal**:
Something the user saves toward: an amount by a date, or an amount every week or month. It has its own **Goal Account**, and its progress is that Account's balance, shown in the Goal's currency (with ≈ when converted).
_Arabic_: هدف
_Avoid_: Savings target, pot

**Date Goal**:
A Goal with a target amount and a target date, e.g. "EGP 20,000 by 12 January". It is **Reached** when the Goal Account holds the target.
_Arabic_: هدف بتاريخ

**Weekly Goal** / **Monthly Goal**:
A Goal with an amount per week or per month and no finish line, e.g. "EGP 500 a week". Each period is checked on its own; a missed period is not carried over. A week starts on the first day of the week of the phone's region (Saturday in Egypt). The user stops it when they like, which is a **Use** of all its money (ADR 0057).
_Arabic_: هدف أسبوعي / هدف شهري

**In progress / Missed**:
In a Weekly or Monthly Goal's list, the period that is still running without its amount is in progress (amber), and one that ended without it was missed (muted). Nothing is asked for a missed one.
_Arabic_: جارٍ / فات

**Goal Account**:
A sub-account that belongs to a Goal, optionally under a real Account (its **parent**). Money reaches it or leaves it only by a **Transfer** (or an Exchange when another currency is really bought), so saving for a Goal is never spending or Income. It can't be picked on an Expense. It carries the Goal's name, and the Goal is there for as long as it is (ADR 0051). A Goal can be deleted only when its Goal Account is at zero, as for any Account.
_Arabic_: حساب الهدف

**Parent**:
The Bank Account or Cash Wallet a Goal Account sits under. The Goal keeps its currency, and its total, Goals included, matches the bank statement (ADR 0051).
_Arabic_: ضمن حساب

**Affordable monthly amount**:
The optional amount per month the user says they can put toward a Date Goal ("What you can put in a month" in the app). Qirsh checks it against the **needed monthly amount**.
_Arabic_: ما يمكنك وضعه شهريًا

**Needed monthly amount**:
(target − Goal Account balance at the start of the month) ÷ **months left**, rounded up to a whole unit. It is worked out once at the start of each month and stays fixed for that month.

**Months left**:
The calendar months until a Date Goal's target date, counting both this month and the target's month. In the last one, everything remaining is needed.

**On track / Behind**:
A Date Goal is on track (green) when this month's Transfers in, less Transfers out, reach the needed monthly amount; a Weekly or Monthly Goal is on track once this period's amount has arrived. Otherwise it is behind (amber). After its target date, a Date Goal that isn't Reached is behind, shows what's left and offers a new date. A Date Goal whose affordable amount is below the needed one offers two fixes, when it is saved and while it is behind (without an affordable amount there is no new date to work out): move the target date to when the plan really finishes, or raise the monthly amount. It never suggests spending less elsewhere unless asked.
_Arabic_: على المسار / متأخر

**Use**:
Ending a Goal by Transferring its whole balance to an Account, a Cash Wallet or External the user picks. The Goal then moves to **Past Goals**. The start of the Trip a Goal is for asks to Use it, once (ADR 0053).
_Arabic_: استخدام المبلغ
_Avoid_: Withdraw, cash out

**Reached**:
A Date Goal whose Goal Account holds the target. The money stays there until the user picks Use or Keep saving.
_Arabic_: اكتمل

**Keep saving**:
Carrying on with a Reached Goal by raising its target and picking a new date. The balance stays.
_Arabic_: مواصلة الادخار

**Past Goals**:
The list of Goals that were used or stopped: Reached when the target was met, else Stopped. Their Entries stay in the history.
_Arabic_: أهداف سابقة

**Put into Goals**:
The Reports section for money moved into Goal Accounts in a month, less what left them, shown apart from spending and Income (ADR 0048).
_Arabic_: محوّل إلى الأهداف

## Security

**App Lock**:
The check that opens Qirsh: a PIN of 4 to 6 digits, with the phone's fingerprint or face beside it when the user turns that on. It asks at launch and whenever Qirsh comes back to the screen. A Device preference, off until the user sets a PIN; only the PIN's hash is stored (ADR 0042).

**Passphrase**:
The user's secret that protects the data for Backups and for a Sync with a new phone. Chosen at the first export or Sync, at least 8 characters; Qirsh can't recover it (ADR 0043).
_Avoid_: Password, PIN

**Recovery Code**:
A generated code, 24 letters and digits, that opens a Backup if the Passphrase is forgotten. It stays the same when the Passphrase changes (ADR 0043), unless the user says they lost a phone (ADR 0064).
_Arabic_: رمز الاسترداد

**Backup**:
An encrypted `.qirsh` file holding all data, delete markers included, restorable on another device with the Passphrase or the Recovery Code, from the Security screen or by opening the file from a file app. Device preferences are not in it (ADR 0043).
_Avoid_: Export (unless you mean a non-encrypted report)

**Replace Import**:
Importing a Backup so that it wipes and replaces all of this device's data, after a warning. A Backup that can't be opened changes nothing.
_Arabic_: استيراد مع استبدال
_Avoid_: Restore

**Merge Import**:
Importing a Backup by combining it with this device's data. For each record, the newer change wins, and nothing here is wiped (ADR 0044).
_Arabic_: استيراد مع دمج
_Avoid_: Sync (that is the same merge, straight from another phone)

**Sync**:
Merging the data of two of the user's own phones directly, while both are open and on the same network. The user starts it by scanning a QR code with one phone from the other's screen, and it updates both phones, or only the other one if they pick that (ADR 0064).
_Arabic_: مزامنة
_Avoid_: Backup, pairing, cloud sync

**Conflict**:
A record that was changed on two devices since they last merged. It is resolved for the whole record, either automatically (Newer wins) or by the user (Ask me), depending on the conflict setting, a Device preference. Until the user picks, this phone's version stays (ADR 0044).
_Arabic_: تعارض
_Avoid_: Collision, clash

**Delete Marker**:
What deleting a record leaves behind: the row stays, flagged as deleted, with a new HLC stamp, so a Merge passes the delete on and the user can undo it. When an Entry is purged after 30 days, its content goes and a bare Delete Marker (id, stamp, deleted) stays for good (ADR 0019).
_Avoid_: Tombstone, soft delete

**HLC stamp**:
The mark of when a record last changed. Stamps made on different phones can be compared, so a Merge can tell which change is newer. What the app makes by itself, such as a built-in Category or a Pending occurrence, has the oldest stamp there is, so anything the user did wins over it (ADR 0044).
_Avoid_: Timestamp, version

**Stable id**:
The id of a record that every phone creates on its own, such as a built-in Category or the auto-created Default Cash Wallet for a currency (extra Cash Wallets get random ids, ADR 0036). It is the same on every phone, so a Merge sees one record, not two.

## Settings

**Money settings**:
Settings that describe the user's money, such as the Default Currency. They travel with a Backup and a Merge, so all of the user's phones share them.

**Device preferences**:
Settings that describe one phone, such as the language, the digits (Western or Arabic-Indic) and App Lock. They stay on that phone and never travel with a Backup or a Merge.
_Avoid_: Local settings

**Onboarding**:
The three steps shown on first launch: Welcome (the language), Default Currency and digits, and an App Lock suggestion. The language and the digits are Device preferences, saved as soon as they are picked. The Default Currency is a Money setting, saved with the Cash Wallet when the last step ends. Back keeps the choices. A phone that gets everything from the user's other phone by a Sync skips the Default Currency, which comes with the data, and picks its digits after that (ADR 0011, 0064).
_Avoid_: Setup, wizard, sign-up

**Quick currency chips**:
The five currencies Onboarding offers beside the full currency list: EGP, USD, EUR, SAR and AED.

**Step dots**:
The row of dots at the foot of Onboarding, one per step, the current one wider.

**Reduce motion**:
The phone's own accessibility setting to cut animation. When it is on, Qirsh's motion is off: screens, sheets, dialogs, pills and numbers change at once, with no sliding or fading (docs/design/theme.md, "Motion").
_Avoid_: Animations off, low-motion mode

## On-device models (v2)

**On-device Model**:
The one language model the beta can download, off until the user turns it on. It helps where OCR and the rules can't read something; Qirsh works the same without it (ADR 0063). The beta has this one model in place of the Reading Model and the Seeing Model, which were planned before OCR and the rules (ADR 0052).
_Arabic_: نموذج على الجهاز
_Avoid_: AI, assistant, chatbot, LLM (in the app's words)

**Reading Model**:
The small language model, downloaded by the user after install, that runs on the phone and turns typed, dictated or imported text into a draft Expense for the user to confirm. Without one there is no quick entry, voice or Inbox import (ADR 0031).
_Arabic_: نموذج القراءة
_Avoid_: AI, assistant, LLM (in the app's words), parser (in v2)

**Seeing Model**:
The model that reads a receipt photo on the phone. It is set only after a Reading Model, and may be the same model; then it reads the photo straight into a draft Expense (ADR 0031).
_Arabic_: نموذج الرؤية
_Avoid_: OCR (in the app's words), scanner, camera model

**Review Item**:
What the Inbox shows, under "To check", when a Bank Message may be about money but Qirsh can't tell what happened, or when a line typed outside Qirsh couldn't become an Entry, such as one with no amount or no words (ADR 0067). That line's words are kept as its suggested Title. For a Bank Message it holds only the details that were read, why it needs a look and what the On-device Model suggests. It has the message's text only while it waits for that model, never in a Backup (ADR 0063). It is not an Entry and changes no balance until the user makes it one or drops it (ADR 0052).
_Arabic_: عنصر للمراجعة
_Avoid_: Unknown transaction, unclassified Entry

**Bank Message**:
A bank's SMS or a banking app's notification that Qirsh reads on the phone into a Pending Entry. It is not kept once it is read: one that clearly isn't a transaction is dropped without a trace, and one that may be becomes a Review Item (ADR 0033, ADR 0052).
_Arabic_: رسالة بنك (رسائل البنك)
_Avoid_: SMS import (it can be a notification), alert

**Watched Sender**:
A sender or app the user picks so that only its Bank Messages are read. SMS senders and apps are picked separately. With no sender picked every SMS, and with no app picked every notification of an app that looks like a bank's, passes a quick money check first (ADR 0033, ADR 0059).
_Arabic_: مرسل متابَع (المرسلون المتابَعون)

**Scan**:
Taking or picking a photo of one receipt, or sharing one to Qirsh from another app (ADR 0068), to be read on the phone with OCR and rules (ADR 0062). It starts a Reading Job.
_Arabic_: مسح إيصال
_Avoid_: Import, capture

**Reading Job**:
A photo of a receipt that was handed over to be read. It waits in the Inbox as "Reading…", then becomes one Pending Entry, or asks the user to fill in what couldn't be read. It and its photo stay on this phone, and the photo is deleted once its Entry is confirmed or discarded (ADR 0061).
_Arabic_: قراءة إيصال
_Avoid_: Scan (that is taking the photo), task

**Possible Duplicate**:
A Pending Entry that looks like another Entry: the same money on the same Account at about the same time (ADR 0060). The Inbox flags it and offers Drop and Keep both; Qirsh never merges or deletes it by itself (ADR 0033).
_Arabic_: مكرّر محتمل

## Splitting a bill (v2)

**Bill Split**:
Working out who pays what on a shared bill, by dish, with tax, service, discount, tip, delivery and a deposit. If the user paid, only their own share is their Expense; the rest goes to External and comes back as Paybacks (ADR 0034).
_Arabic_: تقسيم فاتورة
_Avoid_: Split (on its own; a **Spread** is something else), split bill

**Unfinished split**:
The one Bill Split the user has started and not finished. It is kept on this phone, and in a Backup, until they finish it or start over (ADR 0055).
_Arabic_: تقسيم لم يكتمل
_Avoid_: Draft (in the app's words)

**Dish**:
One line of a Bill Split: a name, how many, and the price of the whole line. Each Dish is shared by one or more People.
_Arabic_: طبق (الأطباق)
_Avoid_: Item, order

**Unclear line**:
A line of a scanned receipt whose numbers can't be told apart: which is the total, the quantity or the price of one. Qirsh asks about one, and uses the answer for the lines printed the same way (ADR 0065).
_Arabic_: سطر غير واضح (أسطر غير واضحة)
_Avoid_: Error, bad line

**Saved answer**:
What the user showed Qirsh, so it asks less: how a shop prints its receipt lines, or what a bank's **wording** (its way of writing one kind of message, without names or numbers) means. It starts as a suggestion, is used without asking after three matching answers in a row, and one correction makes Qirsh ask again. It holds no message or receipt text, and never confirms an Entry (ADR 0066).
_Arabic_: إجابة محفوظة (الإجابات المحفوظة)
_Avoid_: Training, learned pattern, AI memory

**Extras**:
What comes on top of a Bill Split's Dishes: tax, service, discount, tip, delivery and the Deposit. A scanned receipt can add a **Rounding**: the gap of up to 1% between its printed total and its Dishes, tax and service.
_Arabic_: الإضافات (Rounding: فرق التقريب)
_Avoid_: Adjustments, fees (a **Fee** is something else)

**Deposit** (Bill Split):
What one of them had already paid of the bill. It lowers what that person still has to pay, never anyone's share.
_Arabic_: العربون

**Person**:
Someone the user splits bills with: a name kept in Qirsh, never a contact the app reads. A Person has no Account.
_Arabic_: شخص (الأشخاص)
_Avoid_: Friend, contact, member

**Partial Split**:
A dish of a Bill Split shared by percentages instead of equally. The parts must reach 100%.
_Arabic_: تقسيم جزئي
_Avoid_: Custom split, weights

**Payback**:
The money a Person owes the user from a Bill Split: a Pending Transfer from External into the Account the user expects it in, confirmed when it really arrives, on the day it does. Never Income (ADR 0034). One that will never come is deleted like any Entry; it never becomes the user's spending by itself (ADR 0056).
_Arabic_: مستحق (المستحقات)
_Avoid_: Debt, IOU, loan, refund

## Relationships

- An **Expense** has exactly one **Category**, any number of **Tags**, and is paid from one **Account**.
- A **Debit Card** belongs to exactly one **Bank Account**.
- A **Card Payment** moves money from an **Account** or **External** to a **Credit Card**.
- An **Installment Plan** produces one or more **Installments**, and each payment toward one is recorded with the Entry that moved the money (or without one, from External).
- A **Recurring Rule** produces one **Pending** **Entry** per **Occurrence**.
- A **Card Payment** that clears what a **Credit Card** owes ends its Due Day **Reminder**.
- A **Trip** contains **Expenses**, of which some are **Pre-trip Expenses** or **One-offs**. Its **Daily Pool** excludes both.
- Every **Entry** has a **Day's Rate** for converting to the **Default Currency** and to the **Trip Budget** currency.

## Example dialogue

> **Dev:** "The hostel was paid on 2 December for 2 to 6 December. Is that one Expense or four?"
> **Domain expert:** "One **Expense**, **Paid Date** 2 December, **Coverage** of 4 **Nights**. The **Account** loses the full amount on the 2nd, and the **Trip**'s daily figures spread it across the four nights."

> **Dev:** "I paid half my **Credit Card** from my sister's account. Is that **Income**?"
> **Domain expert:** "No. It's a partial **Card Payment** from **External**. The card owes less, and your earnings don't change."

## Brand

**Ledger Q**:
The Qirsh logo: four rounded lines like a ledger page and a tail that makes them a Q. Drawn in code as **QirshMark**, never a Category icon and never inside a list.
_Avoid_: Coin, logo image

**Splash**:
What shows on a **cold start** only: first the phone's own splash (the still mark), then the animated one that draws the Ledger Q and fades into the app. Never on resume.
_Avoid_: Loading screen

**Cold start**:
The app starting as a new process. Coming back to it from the background is a resume, not a cold start.

## Flagged ambiguities

- "LLM" and "OCR model" were used for what are now the **Reading Model** and the **Seeing Model**. Arabic names are not agreed yet.
- "Backed currency" was used to mean what is now the **Display Currency**.
- "Payment" was used for both **Paid Date** and **Card Payment**. As a type, only Card Payment is used.
- "Tombstone" (spec, Backup format) means a **Delete Marker**.
- "Refund" and "payback" were used interchangeably. Both are now **Refund**, which reduces spending and never counts as Income.
