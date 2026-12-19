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

## Editing (amended for #62, 2026-12-19)

Every field of a rule can be changed: kind, name, amount, estimated, Account, Category, how often, start day and reminder. The rule gets a new HLC stamp. What it already made is handled so that no Entry changes behind the user's back and no date is made twice:

- **A Confirmed Entry never changes.** Its values, its stamp and its Paid Date stay.
- **A Pending occurrence still on the schedule takes the new values** (kind, title, amount, Account, Category, estimated) and a new HLC stamp, so the edit wins on Merge. It keeps its id, Paid Date and Tags. Its Legs are written again; a Day's Rate stays only if the currency does, else Confirm settles one.
- **Ids stay as they are:** `stableId('recurring/<rule id>/<yyyy-mm-dd>')`. An occurrence is the rule and a date, so a new date is a new id.

When the start day or the schedule changes, each Entry the rule made stands for the **nearest date on the new schedule** (`Recurrence.nearest`, the earlier one on a tie):

- A Pending occurrence whose date is no longer on the schedule, or comes before the new start, is **deleted** (to Recently deleted, then a Delete Marker once purged, as a discard is). `generateDue` then makes its nearest new date in its place, when that date has come round and isn't taken. So moving rent from the 1st to the 15th turns December's Pending Entry on the 1st into one on the 15th.
- A Confirmed occurrence off the new schedule puts a **Delete Marker on the id of its nearest new date**, so that date is never made: rent paid on 1 November isn't asked for again on 15 November. The marker syncs, so another phone doesn't make it either.
- A discarded Pending occurrence stands for nothing, so an edit that moves the schedule twice doesn't lose the month.
- A date the new schedule adds that no Entry stands for (weekly instead of monthly, or a start moved earlier) is made as for a new rule, back to the 366-day limit.

We chose this over alternatives that kept a "made through" date on the rule (a new synced column and migration) or that stopped an edit from reaching back at all (which loses this month's occurrence when the day moves earlier). Its limit: a Delete Marker it writes is permanent, so a schedule later moved back to that date leaves it out; the user adds that one by hand.
