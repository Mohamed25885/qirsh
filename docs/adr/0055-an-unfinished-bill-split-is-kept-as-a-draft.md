# An unfinished Bill Split is kept as a draft, not as a record

ADR 0034 says how a bill is split and that an unfinished one is kept. This one records how that is stored and what the first version does (#83), on 2026-12-22.

## Three parts

- **The draft** (`BillSplit`, in the domain) is plain data: the dishes with a name, a price and a quantity, the People, and what comes on top. Its amounts are whole minor units.
- **The sums** (`BillSplit.shares`) are worked out from the draft alone.
- **The screens** open on a draft and don't know where it came from. For now it starts empty. A scanned receipt will later fill the same draft (#85), and every dish stays editable, because no reader gets a whole receipt right.

## Stored

- The draft is one row of JSON in the encrypted database (`bill_drafts`, schema 34), written at every change. There is one at most: starting another asks to continue or start over.
- It is in a Backup, which is the whole database, but a Merge leaves it alone: it isn't a record, and two half-typed bills can't be put together.
- A draft this version can't read counts as none.
- **People** are records (`people`): only a name. They are in a Backup and a Merge. A Merge never asks about one, the newest name wins. Finishing a split stamps its People again, so the list by newest stamp is "Recent". The same name typed on two phones makes two People.

## The sums

- A dish is priced as a line, as on the bill: "Mango ×2, 120". The quantity is only shown.
- Service is a percentage of the dishes. Tax is a percentage of the dishes, and of the service too when its switch is on. Each is rounded half up once, for the whole bill, and then shared out.
- Everything is shared out as a Spread is (ADR 0020): rounded down, then one minor unit at a time to the first people. The user comes first.
- A **deposit** doesn't change anyone's share. It lowers what the person who paid it still has to pay. When it was more than their share, they get the difference back.
- A Partial Split is in whole percent. Taking someone out of the bill turns their Partial Splits into equal ones, since the parts no longer reach 100%.
- Changing the currency keeps the typed numbers, as far as the new one has decimals. The usual tax and service follow the currency unless the user changed them.

## Where it starts

From "Split a bill" in the Add menu, and from "Split this bill" on Add Expense. The unfinished split of an open Add Expense form is that form's bill: the form goes back to it without asking, saving the form instead discards it, and changing the form starts it anew.

A receipt's form has the same button, both for one that waits in the Inbox to be checked and for one that needs filling in (#85). Each line of its Description that ends in a price becomes a dish, with its quantity, and all of them can be edited. They have to come to what was paid:

- the dishes alone do: nothing on top;
- they do with the usual tax and service: those are filled in;
- else what is missing becomes a dish of its own, "Everything else", since the reading may have missed one, and what is too much becomes the discount.

With no such line, the bill is one dish, as on Add Expense. The split remembers the receipt it is from, also as a draft. Saving it discards the receipt's Pending Entry in the same step, or the bill would count twice; and a draft whose receipt was confirmed or added meanwhile is dropped.

## Contacts

The phone's own contact picker gives one name, through a small channel of our own (`qirsh/contacts`): Android lets an app read the one contact that was picked, and iOS hands it over, so neither asks for a permission. The iOS side has not been built or run yet (`docs/platform/ios-mac-todo.md`).
