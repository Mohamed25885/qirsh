# Entries keep Local Time; the currency follows where you are, through a swappable location source

Every Entry stores an optional local time and the IANA time zone it happened in (for example Asia/Ho_Chi_Minh), both filled in automatically from the phone and editable. The Paid Date is the calendar day in that zone, so a 2 a.m. ride in Hanoi counts on that Vietnamese day and Trip daily figures follow the traveller's days, not the home time zone. The full Expense form shows the time; quick entry hides it to stay fast.

**Location-Based Currency** pre-selects the currency of the country you're in. The country comes from a **location source** behind one interface. v1's implementation uses the mobile network's country plus the phone's time zone: no location permission, works offline, and switches as soon as the SIM roams. GPS can be added later as a second implementation without touching callers. A setting turns the feature off. When it's off, or nothing is detected, the Trip's last-used currency is the default (as before).

We chose the network and time-zone source over GPS for v1 because it needs no permission prompt, costs no battery and fits a privacy-first app. The trade-off: on a wifi-only phone with no SIM, only the time zone hints at the country.

## Consequences

- Paid Date stays a calendar day (no instant), so day-based budgets never shift. The time and zone are extra fields.
- The location source is faked in tests, like the clock and the rate source.
- An Entry logged for today gets the time now. One for another day gets none, because nobody said when; neither does a Pending Entry the app makes ahead of its payment.
- Changing the time zone of an Entry keeps the moment, so its day and time move with it. Changing its day or time keeps the time zone.
- When the phone can't say its time zone, the Entry is saved without a Local Time.
- The app always shows 24-hour times.
- No offset is stored. When the clocks go back, an hour happens twice and we can't tell which one was meant; the day is right either way.
- The setting is on for a new setup. A phone set up before this worked keeps what it had stored, which is off until the user turns it on.
- iPhones no longer give apps the network's country, so there the time zone decides.
- The suggestion only shows away from home: when it is the Default Currency, nothing changes. It never replaces an amount or an Account the user has already started on.
- A suggested currency behaves as one the user picked: a Cash Wallet switches to that currency's wallet, which is made on save, and a Bank Account or Credit Card stays and converts (ADR 0025).
- In a quick entry it comes before the currency of a card the line names, because a card pays abroad in the local currency. A currency the user types always wins.
- The Trip's last-used currency is that of its newest Expense paid on its days. A Pre-trip Expense was paid at home, so it doesn't count.
