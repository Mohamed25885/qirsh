# Accounts keep their own details; the opening balance is a column; owed is a negative balance

A Bank Account or Credit Card has a name the user picks, and a Credit Card also has a limit, a Statement Day and a Due Day. These live as columns on the Account record, not in a table of their own, because each is one value that is only ever changed with the Account, so a Merge settles them together under one HLC stamp (ADR 0009). A Debit Card is not an Account: it is its own synced record (a name, the last 4 digits and its Bank Account) with no balance and no Legs.

The **opening balance** is a column on the Account too, not an Entry. It is not spending, Income or a Transfer, so making it an Entry would need a fourth kind that every report must remember to skip. An Account's balance is its opening balance plus the sum of the Legs of Entries that aren't deleted (this refines ADR 0005). A Bank Account may start below zero (an overdraft): the form takes the amount without a sign and a "below zero" switch, never a typed minus.

A **Credit Card's balance is negative when money is owed**, as for every Account: an Expense paid with it is a negative Leg, so what it owes goes up with no special case in the ledger. Only the screens turn that into the word "owed" ("EGP 3,200 owed", never a minus sign). A Credit Card starts owing nothing.

An Account can be **deleted only when its balance is exactly zero**, whatever its type, a Credit Card included. Otherwise the repository refuses (`AccountNotSettledException`) and the screen tells the user, in plain words, to settle or move the balance first. This keeps money from silently dropping out of the totals.

The same holds after the delete (2026-12-22). When an Entry is added, edited, deleted or restored and a deleted Account then holds money, or owes it, **the Account comes back** with that balance, as it already did after a Merge (ADR 0044). `AccountsRepository.bringBackWithMoney` does it in the same transaction as the change, with a new HLC stamp. Refusing the change instead was turned down: a mistake in an old Entry could then never be corrected.

## Consequences

- A currency can't be changed after an Account is created, because its Legs are in that currency.
- Deleting a Bank Account also marks its Debit Cards as deleted. Entries paid from a deleted Account stay, but an Expense can no longer be paid from it.
- Deleting asks first, and money left blocks it: an Account at zero shows the Confirm dialog (how many Entries stay under its name), one with money shows the Blocked dialog ("Settle CIB first", with Move money); see GLOSSARY.md (Ask first, Blocked dialog) and ADR 0019 for Entries, which delete at once with Undo.
- Amended by ADR 0036: a Cash Wallet can be edited (its title and default flag) and deleted. A wallet holding money carries its balance to another Cash Wallet or Bank Account first (a Transfer, or an Exchange in another currency).
- The schema is version 2 (`onUpgrade` adds the columns and the Debit Cards table); a test upgrades a version 1 database.
- Amended with the account forms (#50): the schema is version 14, whose `onUpgrade` adds `last4`, a Credit Card's optional last 4 digits (shown on its preview). A Credit Card may now start owing: "I already owe on it" saves the amount as its opening balance, below zero, so its balance is negative like any owed amount. Editing sets both again, so clearing the switch means it owes nothing.
