# A Goal lives as long as its Goal Account

ADR 0026 says what a Goal is. This one records how the first part of it (#72: Goal Accounts and Goals by a date) is stored, merged and shown, on 2026-12-22.

## Storage

- A Goal is two records made together: a row in `goals` (target and its currency, target date, affordable amount, parent) and an Account of the type `goalAccount`, which holds the money and carries the Goal's **name**. A name kept in both places could differ after a Merge.
- **A Goal is there for as long as its Goal Account is.** Deleting one deletes the Goal Account, under the rule for any Account (at zero only, ADR 0015). The `goals` row stays as it is and is never marked deleted. With two markers, a Merge could bring back a Goal with no Account, or an Account full of money with no Goal.
- Every edit of a Goal also stamps its Goal Account. An edit on one phone then counts against a delete on another, and the usual Conflict rules (ADR 0044) decide.
- The parent is a Bank Account or a Cash Wallet, never a Credit Card, which only owes. The Goal Account then keeps the parent's currency, so the parent's total can match the bank statement. The parent and the currency can't be changed later. If the parent is deleted, the Goal stands alone.
- The Goal Account can't be on an Expense, Income, a Refund, a Recurring Rule or an Installment. The repositories refuse it, and the forms never offer it. It can pay a Credit Card: a Card Payment is a Transfer (ADR 0016), and money may leave a Goal to any Account (ADR 0026).

## Checks

- When the target is in another currency, the balance at the start of the month is converted at that month's first rate and everything else at the latest one. The needed amount is then fixed for the month, and progress is today's. The last month is the exception: what is needed is what is left at the latest rate. Otherwise a rate that moved since the 1st would show a Goal as on track while it is still short, or ask for more than is left.
- Converted amounts are rounded to whole units **before** they are compared, so what is shown is what was decided.
- With no rate at all, the Goal shows what it really holds and has no status. It isn't called behind for a rate Qirsh doesn't have.
- The new date counts from what was left on the 1st, or from what is left now when more went out this month than came in.
- An affordable amount that is only short of the rounding (EGP 3,333.50 where EGP 3,334 is needed) still gets there in time, so it gives no warning.
- When every month at the affordable amount would take the plan past 2100, only the second fix is offered.

## Screens

- A Transfer that touches a Goal says under the Accounts what it does to that Goal, before it is saved.
- A Goal is never picked by itself as the other side of a Transfer. A Transfer with no other side can't be saved; before, it was silently saved as External.
- The Goals list has two groups the boards don't draw: **Reached**, and **No rate yet**.

## Left for later tickets

Weekly and Monthly Goals (#73), Use, Keep saving, Past Goals and the Trip link (#74), the notes and reminders (#75) and the Reports line (#76). Their controls on the approved boards are left out until they work.
