# Coverage is stored on the Expense and spread in whole minor units

An Expense that covers more than its Paid Date stores three optional columns on its Entry: `coverage_start`, `coverage_end` (both `yyyy-mm-dd`) and `coverage_unit` (`nights` or `days`). All three are null, or all three are set. Start is stored because a pre-paid stay is paid on one day and starts on another. An Expense with no Coverage covers only its Paid Date, and Coverage is allowed on Expenses only. Nights need at least one night (end after start); Days allow a single day (end on start).

The Account balance never reads these columns: it takes the full amount on the Paid Date (ADR 0001, ADR 0005). Only per-day figures use them.

The spread is pure Dart in `domain/coverage.dart`, in integer minor units (ADR 0005). Each covered day gets the amount divided by the count, rounded down, and **the remainder goes one minor unit at a time to the first days**, so the shares always add up to the total and differ by at most one minor unit. A Night counts as the day it starts on, so 2 to 6 December spreads over the 2nd, 3rd, 4th and 5th. We chose first days over a rounded share on every day because rounding loses or invents money.

**Coverage and the Paid Date are independent.** Changing one never moves the other, because a pre-paid stay can start on any day, before or after it was paid. The form shows the Coverage dates on their own row so this is visible.

Lodging defaults to Nights and every other Category to Days. The default only picks the unit the form starts on, and the user can switch; the stored unit is what counts afterwards.

## Consequences

- Nothing uses the spread yet. It waits for Trip daily figures (#12, #13) and Reports (#16), which are the first readers of it.
- Schema version 7 adds the three columns, with a migration.
- Day arithmetic uses `CalendarDay.plusDays` and `daysUntil`, which work on UTC dates, never on local `DateTime` differences across time zones or clock changes.
