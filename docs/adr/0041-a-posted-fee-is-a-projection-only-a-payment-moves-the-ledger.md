# A posted fee is a projection; only an actual payment moves the ledger

**Status:** accepted (2026-12-21), for #103. Parent spec: #99. Schema v23. It builds on ADR 0022 (Pending), ADR 0023 (recurrence), ADR 0038 (the plan), ADR 0040 (obligations) and the Exchange-fee precedent (ADR 0017).

A plan's fees and commission are **plan-side obligations** (`installment_fees`, ADR 0041), **separate from the principal Installments**. This decision is the ledger rule for them: a charge being **calculated**, **posted**, **payable** and **paid** are four different things, and only an actual payment moves money.

## Fees are their own records

An **`InstallmentFee`** is a plan, a **kind** (`commission`, `processing`, `admin`, `insurance`, `other`), an amount and its currency, a **`PaymentTiming`** (`upfront`, `firstPayment`, `recurring`, `finalPayment`) and — for a recurring fee — the existing **`Recurrence`** (ADR 0023; no second recurrence system). Each occurrence generates its own **`PaymentObligation`** (ADR 0040) with its own posting date, due date and payment records, dated by the plan's policy like the principal Installments. A `commission` kind is a commission obligation; every other kind is a fee.

A commission is **separate from the principal Installments** and is **never spread across them** — that is the `financedCommission` method's job, in ticket #100. The obligation for a commission comes from the plan's own policy (`planObligations`), so adding a `commission`-kind fee row is only for a provider that charges a *second* commission.

## The ledger rule

- **Calculated or posted** — **not** a Confirmed Entry. Posting makes a **Pending projection** on the charged Account (ADR 0022): a Pending `expense` in the Fees Category under the fixed id `stableId('installment-fee/<fee id>/<occurrence>')`, so it is made once and two phones make the same one. It shows in the Inbox as projected and **counts toward nothing**. Like every Pending Entry (ADR 0022, 0038), it carries a Leg on the Account so confirming it knows where the money leaves, but a Leg of a Pending Entry is never summed: balances, budgets and spending filter on Confirmed, so a projection moves no figure.
- **Paid from an Account** — the projection is discarded and a Confirmed **`expense` in the built-in Fees Category** is recorded, titled `<plan> · <fee label>` (e.g. `Laptop · processing`), preserving the link to the fee occurrence. This matches how an Exchange's Fee is already recorded (ADR 0017).
- **Paid from External** — a payment row is recorded with **no Entry** (no Account money moved, so nothing in the ledger).
- **Partial payment** — the amount paid is recorded, the obligation's remaining drops, and the **Pending projection is rewritten to the remainder** rather than duplicated. It stays outstanding until fully paid or cancelled.
- **Never counted twice** — a payment may not exceed what is left on the obligation, so paying the same charge again is refused; confirming never creates a second Entry. The `expense` in Fees is one row, and the projection it replaced is gone.

## The plan's own commission

The plan's **own** commission obligation (from `planObligations`, ADR 0040) is posted by the same pass (`generateFeeDue`) as the fee occurrences: a Pending projection in the request month, titled `<plan> · commission`, that counts toward nothing. Paying it behaves exactly like a fee. A `commission`-kind **fee** row is only for a provider that charges a *second* commission.

## The card, and outstanding fees

`cardDebt` (ADR 0040) sums the confirmed balance plus every outstanding obligation, so an outstanding fee is included **exactly once**. A Pending projection is not an obligation and is never added, so it is never double-counted.

## Surfaces reused

The Inbox shows the projected posted fees; Home Upcoming shows due obligations; Reminders use the charged card's due day (ADR 0024). No new fourth surface. The plan screen gains a fees/commission section in ticket #104.

## Alternatives not taken

- **Posting as a Confirmed Entry.** It would move money the customer has not paid and would count toward spending before it is due.
- **A fee as an Installment.** A fee is not a repayment of principal; keeping it a separate obligation keeps the principal Installments' sum exact and lets a fee have its own timing.
- **A second recurrence system for recurring fees.** The existing `Recurrence` already says every N days/weeks/months/years, counted from a start day, clamping to a short month's last day; a fee reuses it.
- **Duplicating the projection on a partial payment.** Rewriting the one fixed-id projection to the remainder keeps the Inbox honest and the id stable across phones.

## Amendment (2026-12-21, #112): a fee payment follows its Entry

- **Confirming the projection in the Inbox pays the charge.** It records the fee payment, linked to the projection's own Entry, so the plan no longer owes it and refuses a second payment. A projection confirmed before this change gets its payment the next time charges are posted.
- **The payment follows its Entry**, as an Installment's does (ADR 0038): deleting the Entry makes the charge owed again, restoring pays it again, editing its amount, Account or Paid Date changes the payment, and purging removes it.
- **Deleting a plan discards its waiting fee projections** too.
- **What a plan owes is one figure everywhere**: `installmentPlanOwed` counts what is left on the Installments, the commission and the fees, on the plan screen, the plan list and the Accounts tab.
- **A charge is paid once, through restore too.** Restoring a payment whose Installment or fee was paid again meanwhile is refused with its own message; the Entry stays in Recently deleted.
- **A plan outlives its charged Account.** Once that Account is deleted, the plan makes no more Pending Entries, and what is left can still be paid from other Accounts or External.
