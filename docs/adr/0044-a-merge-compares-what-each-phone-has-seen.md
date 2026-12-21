# A Merge compares what each phone has seen

ADR 0007 says a Merge keeps the newer change of each record and that a Conflict is a record changed on both phones since they last merged. Stamps alone say which change is newer, not whether the other phone had already seen the older one. So each phone also keeps, for every phone it knows, the newest stamp it has received from it (`merge_seen`), and a Backup carries that list.

## The rule

For each record both sides have:

- **Same stamp**: the same change, so nothing happens. **Same content, or deleted on both**: the newer stamp is kept without asking.
- **One phone had the other's change** when it made its own: the newer one wins, without asking. This is an ordinary edit after an edit.
- **Neither had the other's**: a Conflict. Under Newer wins the newer whole record is kept; under Ask me it waits for the user, and this phone's version stays.
- **A Pending Entry the app made by itself never beats a decision.** If one phone generated a due occurrence and the other confirmed or discarded the same one, the decision stands however old it is. Otherwise opening a second phone would bring a paid bill back.

The unit is what the user sees as one thing: an Entry travels with its Legs, Tags and Installment payments, so an amount is never mixed with another version's Account.

A phone's clock is moved past every stamp it has, when the app starts and after each import. A later change is then always newer, even on a phone whose clock is behind.

## Ask me

- A waiting Conflict is kept on this phone with the Backup's version (`merge_conflicts`). It is not passed on: another phone importing this one's Backup gets this phone's version by the rule above.
- Picking a version is a change made now, so it gets a new stamp and wins everywhere. Importing the same Backup again doesn't ask twice. A newer change to a waiting record is judged afresh.
- The setting is a **Device preference** (ADR 0011): it says how this phone imports, and an import must not change how it is itself carried out. Switching back to Newer wins leaves the waiting Conflicts waiting.

## Repairs after a Merge

Two valid sets of records can combine into something neither phone allows. These repairs follow from the merged records alone, so both phones make the same ones, and they add no stamps:

- An Entry, rule, plan or limit in a deleted Category moves to Other (ADR 0018). A deleted Tag comes off its Entries. What hangs from a deleted parent goes with it.
- A deleted Account that ends up holding money comes back, because money must never disappear from the totals.
- If a currency has two Default Cash Wallets, the one picked last stays the default.
- A Refund whose Expense was purged loses the link and stays.

After that, Pending Installments and fees are brought in step with the payments that came in.

## Considered and rejected

- **Merging field by field**: it can build a record nobody wrote (ADR 0007).
- **One "last merged" time per phone pair**: it breaks with three phones, or when an old Backup is imported.

## Limits

- If a Recurring Rule's schedule was edited on one phone only, one Period can end up with two Pending occurrences. The user discards one.
- A phone whose clock is far ahead wins until the others catch up, which they do at their next import.
