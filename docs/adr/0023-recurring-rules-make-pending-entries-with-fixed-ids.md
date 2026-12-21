# Recurring Rules make Pending Entries with fixed ids, counted from the start day

A **Recurring Rule** (`recurring_rules`, schema version 10) is a name, an Account, an amount, a Category (Expenses only), a recurrence (every N days, weeks, months or years, counted from a **start day**), whether the amount is **estimated**, and how many days before each occurrence to remind. Salary is a rule whose kind is Income. A rule has no end date: the user deletes it to stop it (a Delete Marker, ADR 0003). Deleting a rule keeps what it already made. A rule can be edited (see Editing, added for #62).

## Dates

Occurrence *k* is the start day plus *k* × N units, worked out **from the start, never from the previous occurrence**, and the day of the month is clamped to the month's last day (`CalendarDay.clamped`, in `domain/recurrence.dart`). A rule that starts on 31 January falls on 28 February (29 in a leap year), then 31 March, then 30 April: it does not slide down to the 28th for good. A yearly rule that starts on 29 February falls on 28 February in a common year and on the 29th again in the next leap year. A Credit Card's Statement Day and Due Day use the same clamp (`CalendarDay.nextDayOfMonth`), so 29 to 31 are valid days (ADR 0015).

## Pending, once

Each occurrence that has come round becomes a **Pending** Expense or Income (ADR 0022), never a Confirmed one. It is made by `generateDue(today)`, which runs when the app starts, when it returns to the foreground, and when a rule is added. The Entry's id is `stableId('recurring/<rule id>/<yyyy-mm-dd>')` (ADR 0009), so:

- running it twice, or after the app was closed for weeks, makes each occurrence once, and a missed one is made late with its own date;
- two phones that both run it make the same Entry, and Merge sees one;
- an occurrence the user confirmed, discarded or had purged (ADR 0019) is never made again, because the check looks at the Entries and at the Delete Markers.

Only occurrences from the last 366 days are made, so a rule given an old start day doesn't flood the Inbox. A rule whose Account has been deleted is skipped and logged; the others still run. A foreign-currency occurrence takes the Day's Rate if one can be had, and otherwise waits without one, as an import does (ADR 0022).

## Estimated amounts

An **estimated** rule makes Pending Entries marked `estimated` (`entries.estimated`). **Confirm refuses an estimated Entry that isn't given the real amount** (`AmountRequiredException`), and the Inbox asks for it, filled with the estimate. A fixed one confirms as any Pending Entry does.

## Never on a Trip

Recurring Entries are never tagged to a Trip. Nothing in the rule has a Trip, and when Trips arrive (#12) a generated Entry must not be given one. This needs a guard test once Trips exist (#12): generate for a rule while a Trip is active and assert the Entry has no Trip.

## Consequences

- `entries.recurring_rule_id` says which rule made an Entry. It is not a foreign key: the Entry outlives its rule.
- Generation runs on start, on return to the foreground (app lifecycle resumed) and when a rule is added, not in the background: an app left open across midnight makes the new day's occurrence when the user next comes back to it. Reminders (ADR 0024) don't depend on it.

## Editing: once per period (amended for #62, 2026-12-19)

Every field of a rule can be changed: kind, name, amount, estimated, Account, Category, how often, start day and reminder. The rule gets a new HLC stamp and remembers the day it was edited (`recurring_rules.edited_on`, schema version 15).

**Periods.** A rule's timeline is cut into periods by its unit: calendar days for daily, ISO weeks (Monday to Sunday) for weekly, calendar months for monthly, calendar years for yearly. With "every N" above 1 a period is N units, counted from the start day's own unit, so occurrence *k* falls in period *k* (`Recurrence.periodOf`). **A rule makes at most one occurrence a period.**

**What counts.** Any Entry the rule made counts for the period its Paid Date falls in: Confirmed, Pending, or discarded and deleted. So does one purged down to a bare Delete Marker: occurrence ids are UUID v5 hashes, so `RecurringRepository.occurrenceIds` reads a marker back to its day by working out the id of every candidate day, and the marker counts for that day's period. A moved Pending one counts for the day its id names, which was in the same period when it moved. `generateDue` never makes a second occurrence in a period that has one. (The search looks back at most two years, which only matters for a rule of every N years.)

**Editing** (`planRuleEdit`, then `RecurringRepository.update`, which runs `generateDue` itself so no caller can skip it):

- A Confirmed Entry never changes: values, stamp and Paid Date stay.
- A live Pending occurrence takes the new values (kind, title, amount, Account, Category, estimated) and a new HLC stamp, so the edit wins on Merge. **It keeps its id**, so ids stay stable: `stableId('recurring/<rule id>/<yyyy-mm-dd>')` names the date an occurrence was first made for, and after an edit an Entry's Paid Date can differ from the date in its id. Its Legs are written again; a Day's Rate stays only if the currency does, else Confirm settles one.
- One in the period of the edit day or later moves to the new schedule's date in its own period: rent moved from the 1st to the 28th moves December's Pending Entry to 28 December, which may be ahead of today. **The Inbox, its badge and Home's banner show only Pending Entries whose Paid Date has come**, as `generateDue` never makes a future one; the app refreshes them when it returns to the foreground, so the moved one joins the Inbox on its day.
- One in an earlier period keeps its date.
- It is discarded (to Recently deleted, as a discard is) when its period has no date under the new schedule (before a later start), or already has an occurrence (a Confirmed one, or an older Pending one that kept its place). The form then says how many were discarded, in one line.

**Edits apply from the current period on.** Once a rule is edited, `generateDue` makes nothing for a period before the edit day's. Monthly turned weekly, or a start moved earlier, makes no back-dated occurrences. A rule never edited behaves as before.

**No Delete Markers.** The edit writes none, so moving a schedule and moving it back blocks no date: the next period is made as usual.

We first mapped each Entry to the nearest date on the new schedule and wrote Delete Markers for dates taken by Confirmed Entries. Review found that it lost or doubled occurrences in some moves and that its markers blocked a schedule from moving back, so the user chose this rule.

**Known gaps.**
- `edited_on` is part of the rule record. Backup, Merge and sync must carry it once that code exists, and a Merge from a client that doesn't know the column must not reset it to null: that would let `generateDue` backfill the periods before the edit.

**Restoring a discarded one (#92, 2026-12-22).** A discarded occurrence is restored only while its rule has no live Entry, Pending or Confirmed, in its period under the rule's present schedule. Otherwise the restore is refused with a message and it stays in Recently deleted. A deleted rule still holds its periods. An occurrence that was *confirmed* and then deleted always comes back: it records money that moved, so a later change of schedule must not keep it away.
