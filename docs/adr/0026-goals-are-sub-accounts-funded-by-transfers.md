# Goals are sub-accounts funded by Transfers, checked against what is affordable

**Status:** proposed (2026-12-13). Built in the next phase, after v1 (#11–#21, #33).

The user wants to save toward a target, e.g. "save and invest EGP 20,000 by 20 March", with an optional monthly amount they can afford. Qirsh should say when the plan doesn't add up. For example, EGP 10,000 in 3 months needs about EGP 3,334 a month, so EGP 2,000 a month can't work.

## Decision

- A **Goal** has its own **Goal Account**, a sub-account. Money reaches it only by a **Transfer** (ADR 0016), so saving is never spending or Income, and progress is the Goal Account's balance from the ledger of legs (ADR 0005). Nothing new is logged.
- **Needed monthly amount** = (target − balance) ÷ months left. If the optional **affordable monthly amount** is below it, Qirsh warns when the Goal is saved and offers two fixes:
  - move the target date to the month the plan really finishes at the affordable amount;
  - raise the monthly amount to what is needed.
- On Home, a running Goal shows **on track** (green) or **behind** (amber, with this month's shortfall and the same two fixes). It never suggests spending less elsewhere unless the user asks. This follows the never-encourage-spending rule.
- **Category Limits** can also sit on a Tag (e.g. "takeaway"). This is a small addition to #15, not part of Goals.

## Not now

Tracking investment value (gold, funds) with a "Value changed" Entry: the user liked it, but it's later than the next phase.

## Why sub-accounts and Transfers

Alternatives were logging contributions against a Goal, or counting any Transfer into linked Accounts. A sub-account reuses the existing ledger and Transfers, keeps one source of truth for progress, and makes "money set aside" visible as its own balance.
