# Expenses separate Paid Date from Coverage

An Expense records two things: when the money left the Account (its Paid Date) and which days the spending is for (its Coverage, counted in Nights or Days). Balances use the Paid Date. Budgets, daily Trip figures and per-day reports spread the amount across the Coverage. We chose this over the usual single date because one model then handles hotels, multi-day tours and pre-paid stays without separate features. Without it, a Trip's daily figures spike on the day a hotel is paid.

## Consequences

- Credit Cards, Installment Plans and Recurring Rules are not special cases of the date model. Each is its own Entry type that produces Pending Entries.
- Every report has to say which date it groups by.
