# Qirsh remembers the user's answers, not the text

**Status:** accepted (2026-12-28), for v2 (#161). The user approved the design, keeping the shop's name, and sharing between phones. Builds on ADRs 0021 (Category rules), 0033 and 0058 (Bank Messages), 0052 (Review Items) and 0065 (unclear receipt lines).

Qirsh asked the same thing again for every receipt of a shop and every message a bank writes the same way. The On-device Model doesn't learn on the phone. What can grow is a small list of the user's own answers, the **Saved answers**, which the rules look at first.

## Decision

- **Two kinds.** How a shop prints its receipt lines (`receipt_layouts`), and what a bank's wording means (`bank_wordings`).
- **Suggest, then stop asking.** The first and second matching answers only fill in the next case for the user to check. After three in a row it is used without asking. Another answer starts the count again.
- **One correction makes it ask again.** Changing the price or quantity of a dish that was read with it is one. So is deleting an Entry that was made, or changing its type, its Account or which way the money went; that is looked at when the next message written that way comes. A dish the answer didn't fit was never read with it, so editing that one is not a correction; an answer that fits no line of a receipt isn't used, and Qirsh asks.
- **Nothing is confirmed.** A learned wording makes a Pending Entry at most, and only when the message gave the amount and the Account for certain. A card paid off is always asked about: the message never says which Account paid (ADR 0058).
- **Nothing is dropped.** A wording learned as "not a transaction" is still a Review Item, which says it can be dismissed.
- **The maths goes first.** A remembered layout is only used for lines the maths left unclear.

## How a shop is known

By its name as the Expense's Title has it, compared like a Category rule's keyword. The name is kept, so the user can see and delete it, without any number of four digits or more. It is whatever the Title says, so a person's name typed there is kept too, and shown in the list. A bill with no name, or with a Title that Qirsh gave it, teaches nothing. A tax number would be steadier, but few receipts have a readable one, and the user couldn't tell from it which shop is meant.

## How a wording is known without its text

- While a message is read, its words are looked up in a **fixed list of words banks use**, in English and Arabic. Each word that isn't in the list, and each number, becomes one blank, and blanks next to each other become one. So names, shops, amounts, cards and codes can't be in it, whatever the message says.
- With fewer than three known words there is no wording, and nothing is learned.
- Only a **hash** of that and the sender is stored, as the record's id. Beside it: what it meant, the user's own Account it was about, and the count. The text and the sender aren't stored. Somebody with the open database could test a guess against the hash, and would learn only that this bank writes that way.
- Another sender is another wording: two banks can mean different things by the same words.
- A prototype was tried on made-up messages, and on real ones that never left the user's computer.

## Where it is kept

- In the encrypted database. Both kinds travel in a Backup, a Merge and Sync like Category rules, and never ask in a Merge: the newer one wins.
- Forgetting one empties its record and leaves the delete marker, so the other phone forgets it too.
- `wording_entries` ties a Pending Entry to the wording that made it, until the user has dealt with it. It stays on this phone.
- `review_items` gets the hash of its wording. Schema version 39.

## Consequences

- **The list of words and the way ids are made are frozen once shipped.** Changing either makes Qirsh forget what it learned about messages.
- A transfer between two of the user's own Accounts can't be told from one message, so it teaches nothing and starts the count again.
- A shop that is read with another name is another shop, and is asked about again.

## Alternatives not taken

- **Keeping the message with its numbers taken out.** Names would stay in it, and ADR 0033 says no.
- **Guessing which words are names.** A wrong guess would keep somebody's name.
- **Dropping a learned "not a transaction" silently.** A wrong one would hide a real payment.
- **Showing the model past answers.** An example made one small model worse in our tests; it needs its own test first.
