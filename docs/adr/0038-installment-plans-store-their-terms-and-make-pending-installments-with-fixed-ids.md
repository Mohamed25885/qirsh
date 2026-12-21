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

## Amendment (2026-12-21): financing methods, rate bases, a 400% cap and a bracketing solver (#100)

Schema **v20**. The quoted rate is no longer assumed to be an annual interest rate, and more than two financing structures can be expressed. The schedule is still worked out from the terms and never stored, so nothing else about the plan changes.

- **`FinancingMethod` replaces `RateType`**: `flat`, `reducing`, `upfrontCommission`, `financedCommission`. The enum **values** `flat` and `reducing` are kept, so a plan persisted before this amendment stays readable; the column is still called `rate_type` for the same reason.
- **`RateBasis`**: `annual`, `monthly`, `oneTime`. A new `rate_basis` column defaults to `annual`, which is what every existing plan is.
- **`InstallmentTerms` + `installmentScheduleFor(...)`** are the entry point; `installmentSchedule({principal, rateBp, method, months})` stays a thin wrapper so every existing caller keeps working and the existing flat/reducing numbers are unchanged.
- **The four methods**: *flat* is interest on the whole principal for the whole period; *reducing* is equal monthly payments on the balance still owed; *upfront commission* is a commission of `principal × rate` charged **once and separately**, with the monthly installment `principal ÷ months` and the commission **never spread across it**; *financed commission* adds the commission to the financed balance and distributes the total across the installments.
- **One rounding policy everywhere**: each installment is `round-half-up(principal ÷ months)` and the **last absorbs the remainder**, so the installments sum exactly and none is negative. 895 ÷ 6 → 149.17 × 5 + 149.15; the canonical 36,000 ÷ 12 and 10,000 ÷ 12 are unaffected. This changes only the split, and only where `principal ÷ months` rounds up.
- **Rate cap 0–400%** (`maxRateBp = 40000`); `parseRateBp()` and `formatRateBp()` handle values above 100%.
- **The True-Cost solver expands its upper bound** instead of bisecting a fixed `[0, 1.0]` monthly range, so a short plan with a high one-time charge (a monthly rate above 100%) still solves; `solveTrueCost` returns null when no rate solves the flows. No annual figure is ever capped.
- **True Cost is a pair**: the **nominal** annual rate (twelve times the monthly rate) is the headline, and the **effective** annual rate ((1 + monthly rate)¹² − 1) is shown alongside whenever the two differ. Both come from the same dated cash flows (purchase outflow at the purchase date, each repayment at its period). For 18% flat over 12 months, nominal ≈ 31.7% and effective ≈ 36.8%.

The rest of the amendment the spec lists — the ledger rule, derived statuses, grace and the NBE posting policy — arrives with the later tickets in this spec (#101–#104). Surfacing the **effective** figure next to the nominal one, and offering the financing method and rate basis in the form, is the UI ticket (#104); this amendment is the domain and schema half.

## Amendment (2026-12-21, #112): a Confirmed payment is never turned back into Pending

Lowering the amount of an Installment confirmed in the Inbox used to turn that Entry Pending again for the rest, which took the money it had already moved out of the balance. A Confirmed Entry now stays Confirmed at its new amount. The rest is owed on the plan and is paid from there.
