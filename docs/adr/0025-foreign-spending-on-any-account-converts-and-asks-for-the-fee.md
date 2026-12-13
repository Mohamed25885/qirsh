# Foreign spending on any Account converts at the Day's Rate and asks for the fee

**Status:** accepted (2026-12-13). To be built in #33.

An Expense can be in a currency different from the Account that pays it, for example USD 20 on an EGP Credit Card abroad. The card's bank converts it, so Qirsh does the same:

- The Account's leg is in the **Account's currency**. It is the foreign amount converted at the **Day's Rate** (ADR 0004, ADR 0017). The user can override the rate, and offline with no cached rate they type one, so they are never blocked.
- The Entry keeps the **original foreign amount and currency**, so the user sees what they actually paid.
- Whenever the spend's currency differs from the Account's, the form asks for a **foreign transaction fee**. The fee is optional. If given, it is saved as its own Expense in the Fees Category on the same Account, atomically with the spend. This follows the same pattern as Exchange with Fee (ADR 0017).
- Quick entry follows the same rule. `20 usd taxi 4521` on an EGP card opens the confirm screen with the rate and the fee field.

## Why

Until now, the Add Entry form and quick entry refused this case (`AccountCurrencyMismatch`). That breaks the most common travel case: paying abroad with a home-currency card. The user decided it is allowed, with the rate applied and the fee asked for.

## Consequences

- The `AccountCurrencyMismatch` refusal is removed in #33.
- The converted amount is an estimate of what the bank will charge. If the statement differs, the user edits the Entry's rate (ADR 0019 keeps the stored rate unless it is changed).
