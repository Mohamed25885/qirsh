# Trip Mode, and how the Daily Budget is worked out

Trip Mode takes Home's place while a Trip is active (#13). The maths is plain Dart in `lib/domain/trip_budget.dart` and nothing of it is stored: it is worked out from the Trip and its Entries each time.

## The figures

- **Daily Pool** = Trip Budget − Pre-trip Expenses − One-offs. **Daily Budget** = Daily Pool ÷ the Trip's days, rounded down. Day-to-day spending never moves it. Adding a One-off, or changing the Trip, does. When those alone go over the Trip Budget, the Daily Budget is zero and the Trip is over by that much from its first day.
- **A day's spending** is the day-to-day Expenses paid that day, with multi-day ones spread over their Coverage (ADR 0020). A share that falls outside the Trip counts on its nearest day, so the days always add up to what was paid. A linked Refund is taken from the days its Expense was for: those it covered, or the day it was paid.
- **Over or under so far** compares the spending of the days so far, today included, with their part of the Daily Pool (today's full Daily Budget included, as on the canvas: 4 × USD 41 − USD 146 = USD 18 saved). It is worked out from the pool, so rounding the Daily Budget down loses nothing.
- **Left in the pool** takes away everything paid, nights still to come included.

## Catch-up

Over by *x*, a Catch-up over *n* days is the Daily Budget − *x* ÷ *n* for the *n* days after today, rounded down so that following it is always enough. It covers all the days left unless the user picks fewer, and a pick is not saved. The shortest period offered is the shortest that works; if none does without asking to spend nothing, or today is the last day, the screen says only how far over the Trip is. Under budget there is no Catch-up, only what was saved.

## Two modes, one tap

- The Home button shows Home Mode until the app is next started. **Pause Trip mode** keeps Home Mode until the user goes back, and is a Device preference (ADR 0011): it is about this phone's screen, not the data. The Trip pill on Home goes back in both cases. A Trip that starts later opens in Trip Mode again.
- As on the canvas, Trip Mode has no bottom navigation. Entries and Accounts are home life, one tap away through Home.
- It shows only the Trip's own Entries, and the Cash Wallets in the Trip's currencies or in one spent in during the Trip. Reminders still notify, because they don't depend on the screen.
