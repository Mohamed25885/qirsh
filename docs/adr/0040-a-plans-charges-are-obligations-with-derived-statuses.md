# A plan's charges are obligations that carry their own dates and derive their status

**Status:** accepted (2026-12-21), for #102. Parent spec: #99. Schema v22. It builds on ADR 0022 (Pending), ADR 0023 (month clamping) and ADR 0038/0039 (the plan and its rate snapshot).

A charge being **calculated**, **posted** (charged to the Account), **payable** (due) and **paid** are four different things. The shipped engine conflated the first two: an Installment's due date was also the day its Pending Entry appeared, and there was no way to say a charge was charged this month but not payable until the next. This decision gives every charge a **Payment Obligation** with its own posting date and payment due date, and makes its status **derived** rather than stored.

## The obligation

A **`PaymentObligation`** (`domain/obligation.dart`) is an amount, a **posting date** (the day it is charged to the Account), a **policy due date**, its own **grace days**, its payment records (the amount paid so far) and whether it was cancelled. It knows its `remaining` (never below zero) and its `effectiveDueDate`.

A plan's obligations are `planObligations({plan, cardDueDay})`: one per principal Installment, plus the commission when the policy charges one. A third kind, `fee`, is reserved for the fees ticket #103 persists.

## Derived status, never stored

**`PaymentStatus {scheduled, posted, due, overdue, paid, cancelled}`** is derived by `paymentStatus(o, today)` from the obligation's dates, its payments and an **injected current date**. **No status column exists**, and no clock value is baked into the database.

- `cancelled` wins over everything; then `paid` when the payments cover it.
- Before the posting date it is `scheduled`.
- From the posting date it is `posted`.
- From the policy due date, and through the grace, it is `due` — the money is payable.
- Past the adjusted due date it is `overdue`.

## Grace shifts the due date

`effectiveDueDate = policyDueDate + graceDays` (ADR 0023's day arithmetic). Grace **shifts** the due date; it is **not** a tolerance window, and an obligation is never Overdue before its adjusted date. The principal's grace and the commission's grace are stored and applied **independently**.

## The policy is data

A **`SchedulePolicy`** is stored on the plan: a `kind`, a `requestDate`, and the two grace values. There is no NBE branch in the engine — the NBE shape is one preset:

- **`simple`**: every Installment is posted and due on its own `installmentDueDate` (what a plan saved before this decision uses).
- **`nbe`**: the commission is **8.45% of the repayment principal**, posted in the **request month** and due the charged card's due day in the **following** month; the **first principal Installment is posted on the 1st of the month following the request month** (5 Feb → 1 Mar) and due the card's due day the month after its posting; later Installments are posted on the 1st of each following month, each due the card's due day the month after. The 25th/27th comes from the card's own `dueDay`, so the policy carries no day of its own. **Not** a last-day-of-month rule.

The commission is a separate obligation only when the plan charges it once and separately (`FinancingMethod.upfrontCommission`). A **financed** commission is already inside the principal Installments, and a **flat/reducing** rate is interest, so neither adds a commission obligation — that is what keeps the same charge from being counted twice (ADR 0038).

`installmentDueDate()` and its month clamping are unchanged (ADR 0023); the simple policy uses it directly.

## What a card owes

The displayed Credit Card **"owed"** is `cardDebt(balance, obligations)`: the **confirmed** ledger balance (the negative balance, as a positive amount) **plus** the plan obligations still outstanding. A **Pending projection** counts toward nothing, so an obligation is added exactly once and a projection is never double-counted. The confirmed balance stays separately identifiable on the `CardDebt` value, so a screen can show the two apart.

## Financial events

`financialEvents(o)` lists the obligation's dated steps — created, posted, due, and paid when it is paid (dated at the **actual payment date**, falling back to the due date only when the caller gave none) or cancelled when it is cancelled. They are derived from the same dates, so nothing extra is stored.

## The card's due day

The NBE due dates are driven by the charged card's **due day** (`accounts.due_day`, ADR 0015), passed to `planObligations` as `cardDueDay`; the card's **statement day** is already stored and is available for a policy that needs it, but the NBE shape does not. Neither is copied onto the plan: the card is the one source of its own days.

## Alternatives not taken

- **Storing a status column.** It would go stale the moment the clock moved, and two phones would disagree; deriving it from dates and an injected "today" keeps one truth.
- **A tolerance window for grace instead of shifting the date.** Shifting is what the provider does: the day it is really due is the policy day plus the grace, and nothing is late before it.
- **An NBE branch in the engine.** Providers differ only in dates and rates, which are data; a preset of data keeps the engine general.
- **Adding a commission obligation for every method.** It would count an 8.45% commission on top of a flat rate that is itself interest, and would double a financed commission already inside the Installments.

## Amendment (2026-12-21, #112): a commission never needs a due day, and True Cost follows the due months

- **An upfront commission is always an obligation.** A plan charged to an Account with no due day (a Cash Wallet, a Bank Account, a card without one) used to make none, so the commission was never posted or owed. Now it is due the day it is posted, as its principal Installments already were. On a `simple` plan it is posted on the request date, or the first due date when there is none, as an upfront fee is.
- **The plan screen lists the payment due date** of each Installment, not its posting date, with the derived status (Scheduled, Posted, Due, Overdue, Paid). `planObligations` takes the plan's payments, so the status is right for principal Installments too.
- **`planTrueCost`** solves the True Cost over the calendar months the charges are really due, counted from the request month. For 8.45% upfront over 6 months under the NBE preset that is 23.4% a year (26.1% effective), not 30.2%. A plan of the simple policy keeps one month between payments, with or without a start date (ADR 0050), so the Flat and Reducing figures are unchanged. The quoted fees a user adds are not part of it.
