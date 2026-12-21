# Installment Plans store their terms, work out their schedule, and make Pending Installments with fixed ids

**Status:** accepted (2026-12-21), for #11. Designs: canvas row 2 `Installment`, row 11 (`InstallmentNew`, `InstallmentZero`, `InstallmentBad`), row 19 (`AccountsPlans`, `AddMenu`, `SettingsV2`), in `docs/design/screens/<page>/`. Schema v19. It builds on ADR 0005 (legs), ADR 0009 (stable ids), ADR 0022 (Pending) and ADR 0023 (fixed-id occurrences).

An **Installment Plan** (`installment_plans`, synced) is a name, a principal in the currency's smallest unit, a **quoted rate** in basis points (0 to 10000, so 18% is 1800), a **rate type** (flat or reducing balance), a period in months, a first due date and the Account it is charged to. The Account's currency is the plan's. Its schedule is **never stored**: it is worked out from the terms every time (`domain/installment.dart`), so there is nothing to drift.

## The schedule

- **Flat:** interest is the principal × rate × months ÷ 12, rounded half up to the smallest unit. The total (principal + interest) is split into equal Installments; the last one carries the rounding remainder. 18% flat over 12 months on EGP 36,000 is EGP 6,480 interest, EGP 42,480 total, EGP 3,540 a month.
- **Reducing:** equal monthly payments on the balance still owed, the monthly rate being rate ÷ 12; each month's interest is rounded half up on the balance, and the last payment clears what is left. 18% reducing over 12 months on EGP 10,000 is about EGP 916.80 a month.
- **0%** is an ordinary plan: no interest, the principal split evenly (the canvas `InstallmentZero`). It is never styled as an error.
- **Due dates** are monthly from the first due date, clamping to a short month's last day (the same rule as a Recurring Rule, ADR 0023).

## True Cost

The **True Cost** is the real yearly cost shown beside the quoted rate: **twelve times the monthly rate at which the Installments' present value equals the principal** (the nominal annual rate), rounded to one decimal of a percent. For 18% flat over 12 months it is **31.7%** (the canvas's figure); a 0% plan is 0%. The monthly rate is found by bisection over the schedule's own amounts, so it reflects the rounding too. A reducing plan's True Cost is its quoted rate.

## Payments and Pending Installments

- **Each Installment becomes a Pending Entry on its due date**, made by `generateDue(today)` at app start, on resume and when a plan is saved (as Recurring Rules do, ADR 0023). The Entry's id is fixed: `stableId('installment/<plan id>/<index>')` (index 0-based), so each is made once, and two phones make the same Entry. Its type is `installment`, its Legs one negative Leg on the plan's charged Account (so confirming it from the Inbox pays it from that Account). An Installment is only made while something is still owed on it; one that was confirmed, discarded or purged is never made again.
- **Confirming** a Pending Installment records a payment toward it (`installment_payments`, synced: plan, index, amount, currency, Account or External, Paid Date, and the Entry's id). A **partial** payment leaves the Installment's fixed-id Entry Pending, rewritten to what is left, so it stays in the Inbox until the rest is paid.
- **Paying from the plan screen** (`payInstallment`) records a Confirmed `installment` Entry paid today from the Account picked (any Account in the plan's currency, or External), and keeps the Pending Entry in step: rewritten to the remainder, or discarded when the Installment is paid in full. A payment from **External** moves no Account, so it has **no Entry**: only the payment record is written, and it lowers what is owed.
- **An `installment` Entry is spending**: money out on Home, in the Cash Flow and in budgets, like an Expense (it has no Category). It is not Income, and a payment from External is not an Entry at all.
- **Payments follow their Entry.** Deleting a payment Entry (or discarding a Pending one) stops its payment counting and brings the Installment back to owed; restoring it pays it again. Editing a payment Entry's amount, Account or Paid Date updates its payment, and a remainder makes the Installment owed again. Purging an Entry removes its payment row. An Installment payment is never duplicated (the Action sheet disables Duplicate, and the repository refuses it).
- **Deleting a plan** soft-deletes it, discards its live Pending Installments (to Recently deleted) and stops making more. Confirmed payments and their Entries stay in the history.

## What the user owes

`installmentPlanOwed` is the schedule's total less everything paid toward the plan, never below zero; `installmentsLeft` counts the Installments not paid in full. The Accounts tab shows each plan under its Credit Card (when charged to one) and in the Installment Plans section with what is still owed, so installment debt is part of what the user owes. Reports (#16) reads the same figures for its "Owed on Credit Cards" section.

## Entry points

Accounts tab: the Installment Plans section lists every plan with its True Cost and "+ New Installment Plan", and a plan charged to a Credit Card also sits indented under that card. The "+" Add menu's New Installment Plan opens the same form. Settings → Manage → Installment Plans lists every plan and adds one. A saved plan opens its own screen (`InstallmentPlanScreen`): Still owed hero, True Cost card, the terms, and the Installments with Paid (green), partial ("EGP 1,540 owed", amber) and Scheduled, each with a sheet to pay.

## Alternatives not taken

- **Storing the schedule as rows.** The terms fully determine it; storing amounts would need migrating whenever a rounding rule changed. Payments are stored because they are facts.
- **Making an Installment an Expense.** It would need a Category it doesn't have, and would blur the plan's own ledger. A new `installment` Entry type keeps the link explicit.
- **Paying from External as a Transfer from External.** External has no balance, and the money never entered an Account; recording only the payment keeps it out of spending.
- **True Cost as an effective annual rate.** The canvas shows 31.7% for 18% flat over 12 months, which is the nominal rate (12 × the monthly rate); the effective rate would be 36.8%. The nominal rate is what the design uses, so it is what is shipped.
