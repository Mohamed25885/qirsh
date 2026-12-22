# A Weekly or Monthly Goal checks each period from its moves

ADR 0026 says what Weekly and Monthly Goals are. This one records how they are stored, checked and stopped (#73), on 2026-12-22.

## Storage

- The `goals` row of ADR 0051 also has `every` (week or month) and `startedOn`. A Goal has a target date or `every`, never both and never neither, and its kind stays: a change of kind would give its earlier periods another meaning. With `every`, the target is the amount for one period.
- **No period is stored.** Each one is worked out from the Transfers dated in it, so an Entry that is added, edited or deleted later corrects its week by itself, and a Merge has nothing more to agree on.
- `closedOn` is set when a Goal ends by Stop (and later by Use, #74), together with the delete of its Goal Account. It tells a Past Goal from one that was deleted. A Goal is over only while its Goal Account is deleted: one that a Merge brings back (the other phone put money in it) runs on, whatever `closedOn` says, and deleting it then clears that.

## Weeks

- v1 has no weeks, so this is the first rule for them. A week starts on the first day of the week of the **phone's region**, from Unicode's CLDR table (Saturday in Egypt, Sunday in Saudi Arabia, Monday in most of Europe and when the region isn't known). The region is the country of the **SIM card**, which stays the same while travelling. It isn't the language's: a phone in Egypt set to "English (United States)" still has Saturday. Without a SIM card, and on an iPhone, which doesn't say, it is the country of the phone's first language.
- It is a fact about the phone, not a setting, and isn't stored. Two phones set to different regions can draw a week's edges differently; the money and the total are the same.

## Checks

- A period is on track when what came in, less what went out, reaches the amount. What is over or missing never moves to the next one. When more went out than came in, that has to come back too: EGP 100 out of a EGP 500 week leaves EGP 600 short.
- The list starts with the period the Goal was made in, or that of its earliest Transfer when that is before. It shows the latest 12.
- Changing the amount changes it for the earlier periods too. Keeping each period's old amount would need a record per period.
- In another currency, a period that is over uses the rate of its last day, so it doesn't change later. (Offline that can be the nearest day's rate, until its own arrives.) The current one and the total use the latest rate.

## Stop

- Stop is ADR 0026's Use: one Transfer (or Exchange) of the whole balance to a Cash Wallet, a Bank Account or External, and the Goal Account is deleted in the same transaction. It shares its code and its sheet with deleting a Cash Wallet that holds money (ADR 0036), without the Fee: a Fee is an Expense, which a Goal Account can't have.
- An empty Goal only asks. One below zero has to be put right first.
- The board shows a reminder switch. It is left out until the reminders work (#75).
