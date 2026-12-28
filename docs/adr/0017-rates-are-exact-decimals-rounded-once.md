# Rates are exact decimals, rounded once; an Entry keeps its rate; the rate cache stays on the phone

A rate is stored as a **decimal string** (`30.93`, `0.0000395`), parsed into an exact integer and a scale in `domain/rate.dart`. It is never a double that gets reused in maths. (A JSON number from a rate source is turned into its own shortest text first, so what the source printed is what is kept.) Converting an amount is one exact integer calculation followed by **one rounding, half away from zero, to the target currency's smallest unit**: 10.00 USD at 30.93 is 309.30 EGP, 0.01 USD at 30.5 is 0.31 EGP, 0.01 USD at 25,050 is 251 VND, and 0.01 EGP at 0.0063 is 0.000 KWD. Nothing is rounded before or after, and each Entry is converted on its own, so totals are sums of already-rounded values.

**An Entry keeps its Day's Rate** (ADR 0004) in three columns: `day_rate` (the decimal), `day_rate_to` (the currency it converts to, the Default Currency when the Entry was saved) and `day_rate_kind` (`fetched`, `stale`, `manual` or `implied`). They are null for an Entry in the Default Currency. The rate is read once, at save time, and never recomputed, so the converted value doesn't change when rates move or the Default Currency does. An **Exchange** stores its own implied rate (what it received over what it sent, 10 significant digits, kind `implied`) and is never counted in totals.

**The rate cache** (`cached_rates`: base, quote, day, rate) is **not a synced record**: it has no HLC stamp or delete marker, because each Entry already keeps the rate it used, and every phone can fetch the same rates itself. One row is one direction of one pair for one day; the latest rate is kept under the day it was fetched. A day in the future counts as today. Past days are fetched once and never again. Today's rate is fetched again when the cached one is over about 6 hours old (the fetch time is kept in memory, so the first use after a launch fetches it once more); offline, the cached one is used and marked **stale**.

**Order of rate sources** (ADR 0002): fawazahmed0/exchange-api (jsDelivr, then its `currency-api.pages.dev` mirror), then Frankfurter v2. With none reachable, the cached rate for the closest other day is used and marked **stale**; with no cache at all the user types a rate (kind `manual`). Entries save with a rate or not at all: saving a foreign-currency Entry with no rate is refused. An Exchange's **Fee** is an Expense in the sending Account's currency and needs a rate like any other; with none cached the form offers the same "type a rate" step for the Fee, and the repository accepts it (kind `manual`), so an Exchange is never blocked offline. If a rate is still missing, the error names the two currencies.

**Amended 2026-12-28 (#180): every currency's rate, once a day.** The user wants a rate on every row of the CurrencySheet, which until now showed only the pairs Qirsh had happened to convert. When Qirsh is opened or comes back, it fetches the Default Currency's latest rates against every currency, in one request and at most once a day, and caches them as ordinary rows (EGP to USD, EGP to EUR, and so on).

- The sheet needs them the other way round, so it **inverts them to show them**, to 10 significant digits. The inverted rate is never cached and never converts an Entry. A pair's own rate wins over an inverted one of the same day.
- One request for the base is why they are cached that way round: the other direction would take some 150 requests.
- When a new day's rates are in, the older days' go, or 150 rows a day would pile up. Those of the user's own currencies (their Accounts and Display Currency) stay, so a past day's rate is still found offline.
- With no network nothing changes: the older rates stay, marked with their day, and it is tried again the next time.
- The request says which Default Currency the user has and nothing else, as every rate request already does.

## Consequences

- Home's month totals now convert every Entry with its own Day's Rate. An Entry whose rate converts into some other currency than today's Default Currency (it was saved before the Default Currency changed) goes a second hop at the latest rate, each hop rounded once, and Home says the totals are approximate. With no rate for that hop it is left out of the sums but never hidden: Home shows how many Entries were not counted.
- The Display Currency (a Money setting, so it syncs) is converted at the latest rate each time Home is shown, and is never stored.
- A rate is one direction. The cache doesn't invert a rate, because the inverse of a rounded decimal isn't exact.
- Changing the stored format of a rate (or its rounding) would change old Entries' converted values, so both are fixed.
