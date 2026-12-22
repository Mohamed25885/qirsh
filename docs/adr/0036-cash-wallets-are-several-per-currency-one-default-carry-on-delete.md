# Cash Wallets are several per currency, one is the default, and deleting one carries its money first

**Status:** accepted (2026-12-20), for #90. Designs: canvas row 21, `docs/design/screens/<page>/21-cash-wallets-90`. It amends ADR 0009 and ADR 0015.

A currency may now have more than one **Cash Wallet**. Each has an optional title (its `name`; an untitled wallet reads "Cash") and one of them is its **Default Cash Wallet** (`accounts.is_default`, schema v17, synced).

- **Ids.** The auto-created wallet for a currency keeps the stable id `cash-wallet/<currency>` (ADR 0009); a wallet the user adds gets a random UUID. When a currency has no live wallet and its stable-id row is a Delete Marker, the next use revives that row as an untitled default wallet, so `cash` quick entry stays on the same id.
- **Default.** There is exactly one default wallet per currency. `ensureCashWallet`, the `cash` keyword in quick entry, the Inbox import, a new Entry in that currency, the Default Currency change, Home and Trip quick entry all resolve to it. Deleting the default promotes another wallet of that currency: the stable-id one if it is still live, otherwise the oldest HLC stamp. If none remains, the next use creates one. On Merge (v3), if two wallets of a currency are marked default, the newer HLC stamp wins and the other is cleared.
- **Titles.** The first wallet of a currency may be untitled, and its default switch is on and locked. A second or later wallet in a currency needs a title (the form says so in amber and disables Add). A wallet may be saved without a title only when no other wallet of its currency is untitled. The currency can't change after creating. Earlier wallets can be edited (title, default) from the Accounts tab.
- **Delete with carry.** A Cash Wallet holding money is deleted by moving its balance first: the destination is any other Cash Wallet or a Bank Account (never a Credit Card). Same currency: a normal Transfer. Another currency: an Exchange at the Day's Rate for the pair (displayed as the destination's currency against the wallet's; the user may type one), with an optional Foreign transaction fee as an Expense in Fees taken from the wallet first, so the amount exchanged is what remains after the fee and the wallet ends at exactly zero. The Entries of the deleted wallet stay in history under its name. An empty wallet asks with the amber ConfirmSheet. When there is no eligible destination, the sheet shows an InfoBanner, an "Add an Account" outline and a disabled "Move and delete".
- **Opening Balance.** A new Cash Wallet may be given an optional Opening Balance; it counts toward the balance and is not an Entry (ADR 0015).
- **Carry is one transaction.** `EntriesRepository.moveWalletAndDelete` writes the Transfer or the Exchange (and Fee) and deletes the wallet together.
- **Changing the carry later** (2026-12-22). When that Transfer or Exchange is deleted, or a Transfer's amount is changed, the wallet comes back with the money it now holds (ADR 0015). It is the default only when its currency has no other wallet. Undo moves the money out again and leaves the wallet there, empty: the user can delete it again. It keeps the title it had, so an untitled one can stand next to another untitled one, as after a Merge; either can be given a title. When it comes back as the default its stamp is new, so on a Merge it can win over a default picked earlier on the other phone.

## Alternatives not taken

- **Keep one wallet per currency (ADR 0009).** People keep cash in several places (a drawer, travel money); deleting a wallet to merge them lost the history link.
- **A separate title column.** `accounts.name` already holds what the user called an Account and is null for a Cash Wallet; it now means the optional wallet title.
- **A default for Accounts in general.** Only Cash Wallets have a default: a Bank Account is always picked by name.
- **Unset or multiple defaults.** Every currency with a wallet has exactly one default, so `cash` and new Entries never have to guess.
- **Cascade-deleting the Entries.** They stay in history under the wallet's name, as for any deleted Account (ADR 0019).
- **Carrying a fee on top of the whole balance.** The wallet would end below zero and could not be deleted; the fee is taken from the balance first.
