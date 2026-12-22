# Goals are sub-accounts funded by Transfers, checked against what is affordable

**Status:** accepted for v2 (proposed 2026-12-13, extended and accepted 2026-12-19, amended 2026-12-22). Built after v1 (#11–#21, #33). The Goal screens are designed and approved: follow the Goals rows in `docs/design/screens/`.

The user wants to save toward a target, such as "save and invest EGP 20,000 by 20 March", "save EGP 500 every week" or "save EGP 10,000 a month", with an optional monthly amount they can afford. Qirsh should say when the plan doesn't add up. For example, EGP 10,000 in 3 months needs about EGP 3,334 a month, so EGP 2,000 a month can't work.

## Decision

### What a Goal is

- A **Goal** has its own **Goal Account**, a sub-account. Money reaches it only by a **Transfer** (ADR 0016), or by an **Exchange** when the user really buys another currency. Saving is never spending or Income, and progress is the Goal Account's balance from the ledger of legs (ADR 0005). Nothing new is logged.
- **Three kinds:**
  - **By a date** ("EGP 20,000 by 12 January").
  - **Weekly** ("EGP 500 a week") and **Monthly** ("EGP 10,000 a month"). These have no finish line. Each period is checked on its own ("This week: EGP 300 of 500"), a running total is kept, a missed period is not carried over into the next, and the user can stop the Goal at any time.
- **Any currency.** The Goal has a target currency (for example USD 1,500 for Vietnam). The Goal Account holds the currency the money is really kept in. When they differ, progress is converted at the latest rate, like the Display Currency, and shown with ≈. No Exchange is logged unless the user really buys the currency.
- **An optional parent Account.** A Goal Account may sit under a real Account (CIB › Vietnam). The parent then shows its own balance, a line "+ EGP 7,000 in Goals" and a total that matches the bank statement. Without a parent, the Goal Account stands alone.

### Keeping saving and spending apart

- A Goal Account is **hidden from the Expense form and quick entry**. Money leaves it only by a Transfer (or Exchange) to another Account, so saving and spending never cancel each other out on the same screen.
- **Taking money out when it's needed** is a Transfer from the Goal Account to any Account. Progress drops by that amount, and the Goal shows behind if that applies. Nothing blocks it.

### Checks

- **By a date: needed monthly amount** = (target − balance at the start of the month) ÷ months left, rounded up to a whole unit. It is worked out once, at the start of each month, and stays fixed for that month, so it doesn't shrink as money arrives. A Goal is on track once this month's Transfers in, less Transfers out, reach it.
- **Months left** are calendar months, counting both this month and the target's month (from December to 22 March is 4). In the last month everything remaining is needed. After the target date the Goal is behind, showing what's left, and offers a new date.
- If the optional **affordable monthly amount** is below the needed one, Qirsh warns when the Goal is saved and offers two fixes:
  - move the target date to the same day of the month the plan really finishes in at the affordable amount (EGP 8,000 left at EGP 1,500 a month takes 6 months, so 22 March becomes 22 May);
  - raise the monthly amount to what is needed.
- The warning never blocks: the plan can also be saved as it is.
- **Another currency:** when the target's currency isn't the Goal Account's, the needed monthly amount is in the target's currency and uses the rate at the start of the month, so it stays fixed too. Progress keeps using the latest rate.
- **Weekly and Monthly:** a Goal is on track for the period once that period's amount has arrived. A week starts on the first day of the week of the phone's region (Saturday in Egypt).
- On Home, a running Goal shows **on track** (green) or **behind** (amber, with this period's shortfall and, for a date Goal, the same two fixes). It never suggests spending less elsewhere unless the user asks. This follows the never-encourage-spending rule.

### Deleting

A Goal follows the same rule as an Account (ADR 0015). While its Goal Account holds money, the Blocked dialog asks to move the money out first. At zero, the Confirm dialog asks, and its Entries stay in the history.

### Reaching, using and Trips

- A reached date Goal shows **Reached**. The money stays in the Goal Account until the user taps:
  - **Use**: the whole balance is Transferred to an Account, a Cash Wallet or External that the user picks (the parent is preselected), and the Goal closes into **Past Goals**;
  - **Keep saving**: the target is raised.
- Stopping a Weekly or Monthly Goal offers the same Use step.
- A Goal may be linked to a **Trip**, also before the Trip exists ("Not created yet"). Creating that Trip offers the Goal's target amount as the Trip Budget, and the Trip's start triggers Use.

### Reminders and Reports

- Weekly and Monthly Goals offer a local reminder at the start of each period ("Put EGP 500 toward Vietnam"), on by default, through the reminder planner (ADR 0024).
- Date Goals get **motivating notifications**: at most one a week, in the daytime, picked from a fixed list of calm lines about the Goal's progress ("Vietnam: EGP 14,000 of 20,000 saved"). Never guilt, never "spend less". Each Goal has an off switch. The lines are written in English and Arabic when the copy is reviewed.
- Reports show **Put into Goals** as its own line, apart from spending and Income, the way External inflows are shown apart.

### Also decided

- **Category Limits** can also sit on a Tag (e.g. "takeaway"). This is a small addition to #15, not part of Goals.

## Not now

Tracking investment value (gold, funds) with a "Value changed" Entry: the user liked it, but it's later than Goals.

## Why sub-accounts and Transfers

Alternatives were logging contributions against a Goal ("set aside" amounts inside a shared Account, with an "available" figure next to every balance), or counting any Transfer into linked Accounts. On 2026-12-19 the user preferred moving the money "so they don't cancel each other". A sub-account reuses the existing ledger and Transfers, keeps one source of truth for progress, and makes money set aside visible as its own balance. Converting a foreign-currency Goal's progress at the latest rate, instead of forcing every Transfer into an Exchange, keeps the Account showing what the user really holds.
