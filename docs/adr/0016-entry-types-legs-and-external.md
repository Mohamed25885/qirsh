# Each Entry type has fixed Leg rules; External is a missing Leg; a Card Payment is a Transfer into a Credit Card

The Entry types are Expense, Income, Refund, Transfer and Card Payment, stored in `entries.type`. Their Legs (ADR 0005) are built by pure functions in `domain/ledger.dart`: an Expense has one negative Leg, Income and a Refund one positive Leg, a Transfer between two Accounts two Legs that cancel out. **External has no balance, so money to or from it is the absence of a Leg**: a Transfer from External has one positive Leg, a Transfer to External one negative Leg, and a Card Payment from External one positive Leg on the card. Nothing else records "External", so the sign of the one Leg is the direction.

A **Card Payment is a Transfer whose destination is a Credit Card**. The Add Entry screen has no separate Card Payment tab: choosing a Credit Card as the destination of a Transfer saves a Card Payment. It stays its own type so reports can find it. Any amount is allowed, including more than is owed.

A **Refund** may be linked to an Expense, in a nullable `entries.refund_of_entry_id` column. A Refund always carries a Category: the chosen one, or a copy of the linked Expense's, so it reduces that Category's spending even if the Expense is later deleted. The schema is version 3 (`onUpgrade` adds the column; a test upgrades a version 2 database).

Home's three figures come from the type and the sum of an Entry's Legs, never from the Legs alone: **money in** is Income, **money out** is Expenses less Refunds, and **External inflows** are Transfers and Card Payments whose Legs sum above zero. A Transfer never appears in money in or out.

## Consequences

- Money sent to External by a Transfer is not shown on Home: it is not spending, and Home has no line for it yet.
- A Transfer needs both sides in one currency. Moving money between currencies is an Exchange (an Entry type of its own with two Legs, ADR 0017).
- Home's figures cover the current calendar month by Paid Date, and convert other currencies to the Default Currency with each Entry's Day's Rate (ADR 0017). An Exchange is in none of them.
- A Refund may exceed the Expense it is linked to. Nothing checks it yet.
