# Foreign spending on any Account converts at the Day's Rate and asks for the fee

**Status:** accepted (2026-12-13), built in #33. Installments follow it too (user decision, 2026-12-20).

An Expense can be in a currency different from the Account that pays it, for example USD 20 on an EGP Credit Card abroad. The card's bank converts it, so Qirsh does the same:

- The Account's leg is in the **Account's currency**. It is the foreign amount converted at the **Day's Rate** (ADR 0004, ADR 0017). The user can override the rate, and offline with no cached rate they type one, so they are never blocked.
- The Entry keeps the **original foreign amount and currency**, so the user sees what they actually paid.
- An original in the **Default Currency** is what counts in totals, Budgets and lists, exactly: it is never worked back from the rounded leg.
- An imported spend waits in the Inbox with no one to ask, so its fee is asked for when it is confirmed.
- Whenever the spend's currency differs from the Account's, the form asks for a **foreign transaction fee**. The fee is optional. If given, it is saved as its own Expense in the Fees Category on the same Account, atomically with the spend. This follows the same pattern as Exchange with Fee (ADR 0017).
- Quick entry follows the same rule. `20 usd taxi 4521` on an EGP card opens the confirm screen with the rate and the fee field.

## Installments follow the same rule

- An Installment, a commission or a plan fee can be paid from an Account in any currency. The payment toward the plan stays in the **plan's currency**, so what is still owed is exact; the Account's Leg is the converted amount, and the same rate line and fee field are shown. Until #33 such an Account was refused.
- A purchase in another currency than the plan's Account already converts once, when the plan is made (ADR 0039). Its foreign transaction fee is asked for on the New Installment form and saved as an upfront fee of the plan (ADR 0041), because the bank charges it once, on the purchase, and not on each Installment.
- A payment from External is never converted and has no fee: no Account of the user's moves.

## How it is stored

- An Entry has four more columns, all set or all null: `original_amount`, `original_currency`, `original_rate` and `original_rate_kind`. The rate turns the original into the Leg.
- The **Day's Rate** of the Entry stays what it was: Account's currency to Default Currency. When the original is in the Default Currency it is the same rate the other way round, so what the user paid is what counts in their totals, and they are asked for one rate and not two.
- Editing the amount edits the original and converts again at the kept rate. Duplicate spends the original again, at the new day's rate, without the fee.
- The form keeps a currency only when the user picked it with the currency pill. Otherwise the amount follows the Account, as before. With a Cash Wallet chosen, picking a currency switches to that currency's wallet: cash is usually paid in its own currency.
- A foreign amount the app imports with no one there to type a rate (offline, nothing cached) can't be made Pending and is reported as failed.

## Why

Until now, the Add Entry form and quick entry refused this case (`AccountCurrencyMismatch`). That breaks the most common travel case: paying abroad with a home-currency card. The user decided it is allowed, with the rate applied and the fee asked for.

## Consequences

- The `AccountCurrencyMismatch` refusal is gone.
- The converted amount is an estimate of what the bank will charge. If the statement differs, the user edits the Entry's rate (ADR 0019 keeps the stored rate unless it is changed).

**Added 2026-12-24 (#71):** a Pending Expense can be given another currency while it is checked, because a receipt or a message may have been read wrong. Cash then comes from that currency's Cash Wallet; any other Account stays and is converted again. A plan's charge and a Payback keep theirs, and so does every Confirmed Entry.
