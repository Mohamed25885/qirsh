# Recurring Rules make Pending Entries with fixed ids, counted from the start day

A **Recurring Rule** (`recurring_rules`, schema version 10) is a name, an Account, an amount, a Category (Expenses only), a recurrence (every N days, weeks, months or years, counted from a **start day**), whether the amount is **estimated**, and how many days before each occurrence to remind. Salary is a rule whose kind is Income. A rule has no end date: the user deletes it to stop it (a Delete Marker, ADR 0003). Deleting a rule keeps what it already made. A rule can't be edited yet: delete it and add another.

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
