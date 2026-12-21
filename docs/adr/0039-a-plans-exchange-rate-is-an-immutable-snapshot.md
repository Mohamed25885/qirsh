# A plan's exchange rate is an immutable snapshot

**Status:** accepted (2026-12-21), for #101. Parent spec: #99. Schema v21. It builds on ADR 0017 (rates are exact decimals, rounded once) and ADR 0038 (the Installment Plan).

An **Installment Plan** may be made for a purchase in one currency and repaid in another. Today a plan stores a single `principal` + `currency` and is always same-currency; this decision extends it to store the purchase and the repayment **independently**, with the rate they were converted at kept as a **snapshot** that never moves.

## What a cross-currency plan stores

1. The **original purchase amount** and its **currency** (`purchase_amount`, `purchase_currency`).
2. The **converted repayment principal** and its **currency** (the existing `principal` + `currency`).
3. The **exchange rate**, as an exact decimal (ADR 0017).
4. The rate's **source kind**, reusing `RateKind` (`manual` for a typed rate; `fetched` for a future external source).
5. The rate's **effective date** (the day the rate is for).
6. The rate's **recorded date** (the day it was recorded or fetched).

Both amounts are stored independently: the purchase is a fact about the purchase, the repayment principal is a fact about what is owed. The **schedule is always worked out in the repayment currency**, so nothing about the engine changes — it never sees the purchase currency.

`ExchangeRateSnapshot` (`domain/exchange_rate_snapshot.dart`) is the immutable value: rate, kind, effective date, recorded date. Converting a purchase uses the snapshot's own rate, with the exact-decimal arithmetic of `Rate` (ADR 0017) and integer minor units — never a `double`, and never today's rate.

## Why a snapshot, and not a live rate

- **A historical plan never changes because the market moved.** The rate the user agreed to is what the plan was made at; showing a different figure later would make the plan's own numbers disagree with the provider's.
- **Nothing is fetched silently.** Opening, viewing or recalculating an existing plan never re-derives or re-fetches its rate.
- **The purchase date, the rate's effective date, the rate's recorded date and the installment request date stay distinct.** They are different facts and are never conflated. (The commission and installment posting/due dates arrive with ticket #102.)

## The four dates

The spec keeps four dates distinct; they are never conflated.

- **Purchase date** (`purchase_date`): when the purchase was made.
- **FX effective date** (`exchange_rate_effective_date`): the day the rate is for (usually the purchase date).
- **FX recorded date** (`exchange_rate_recorded_date`): when the rate was entered or fetched.
- **Installment request date**: when the plan was requested. It drives the NBE posting policy, so it is added with that policy in **ticket #102**; it is deliberately not in schema v21.

## Same-currency plans

A same-currency plan is unchanged: it has no purchase, no rate and no snapshot (all four rate columns and both purchase columns are null). The purchase currency is then the repayment currency, and `isCrossCurrency` is false. Existing plans migrate with these columns null, so they are untouched.

## Alternatives not taken

- **Storing one `principal` and converting on the fly.** It would need the purchase currency kept somewhere anyway, and would make the plan's numbers depend on when it is read.
- **Reusing the Entry-level `DayRate`.** A plan is not an Entry: its rate is a fact about the plan, not about a day's spending, and it must outlive any rate cache. The snapshot reuses `Rate` and `RateKind` but is its own type.
- **Re-fetching the rate when the plan is viewed.** It would let a historical plan's figures drift, which is exactly what the spec forbids.

## Mixed precision

Currencies with 0, 2 and 3 minor-unit decimals convert correctly, in either direction, because `Rate.convert` (ADR 0017) does one exact integer calculation followed by **one rounding, half away from zero, to the target currency's smallest unit**. KWD 1.500 at 4.75 EGP/KWD is EGP 7.125, rounded once to EGP 7.13.
