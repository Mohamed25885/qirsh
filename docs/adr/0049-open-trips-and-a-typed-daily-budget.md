# A Trip may have no last day, and a Daily Budget the user types

Agreed with the owner on 2026-12-22 (#130). It changes ADR 0045, where a Trip had a last day and a Trip Budget, and ADR 0046, where the Daily Budget was always worked out.

## What a Trip needs

A **Trip Budget**, a **Daily Budget** the user types, or both, in one currency. With no last day the Daily Budget is required: there are no days to share a Trip Budget over.

## Which one counts

- A typed Daily Budget is the reference for the ring, for what was saved and for Catch-up. Only day-to-day spending counts against it, as before.
- The Trip Budget is then a separate limit: the Daily Pool card still shows what is left of it. Using it up doesn't change the Daily Budget, because the user said what a day may cost.
- The form says in amber when the Daily Budget over the Trip's days adds up to more than the Trip Budget. It doesn't refuse it: which of the two is wrong is the user's to say.
- Without a typed one, the Daily Budget is worked out as in ADR 0046.
- An Expense in another currency is worth what it was on its own day, as in ADR 0045.

## No last day

- The Trip takes up every day from its first until the user ends it. Two Trips still never share a day, so a later Trip can't be added until the open one has an end date. The form says so.
- A Catch-up has no days left to use, so it is over 14 days, or the 7 or 3 the user picks.
- The day bars go up to today, or to the last day already paid for, so a hotel's nights to come are not counted today.
- Once ended it can be taken up again at any time, unless another Trip has some of its days.

## Storage

`trips.end_date` and `trips.amount` may be null, and `trips.daily_amount` is new (schema v29). SQLite can't make a column nullable in place, so the table is rebuilt.

## Rejected

- **A far-off last day for "no end".** It would divide the Trip Budget by thousands of days and show up as a date somewhere.
- **The smaller of the two budgets wins.** The figure would move for reasons the user can't see.
