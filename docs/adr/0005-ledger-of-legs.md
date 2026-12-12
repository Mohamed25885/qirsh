# Balances come from a ledger of legs

Every Entry is stored as one or more **legs**. A leg is one Account, a signed amount and its currency. An Expense has one leg. A Transfer or Exchange has two (out of one Account, into another). A Card Payment from External has one leg on the Credit Card, because External has no balance. An Account's balance is the sum of its Confirmed legs. We chose this over one row per Entry with a "from" and "to" column because every kind of money movement then uses the same rule, and a Transfer can never be miscounted as spending or Income: spending and Income come from the Entry's type, balances come only from legs.

## Consequences

- Amounts are stored as integers in the currency's smallest unit plus an ISO 4217 code. No floating-point money.
- Coverage is never stored per day. Reports spread an Expense across its Coverage when they run.
