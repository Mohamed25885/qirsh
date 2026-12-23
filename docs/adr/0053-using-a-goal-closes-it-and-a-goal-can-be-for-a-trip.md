# Using a Goal closes it, and a Goal can be for a Trip

ADR 0026 says what Use, Keep saving, Past Goals and the Trip link are. This one records how they work (#74), on 2026-12-22.

## Use and Past Goals

- **Use is the Stop of ADR 0057**, with its own words: one Transfer (or Exchange) of the whole balance, and the Goal Account is deleted in the same transaction. The Goal's row stays, with `closedOn`.
- The row also keeps `reached` and `usedByEntryId`. Whether the target was met can't be worked out later in another currency, as rates move. A Past Goal's amount and where it went are read from that Entry, so correcting the Entry corrects them. If the Entry is deleted or lowered, the Goal comes back with the money it holds again (ADR 0015) and leaves the Past Goals. Undoing that leaves the Goal live and empty, to use again or delete.
- A Past Goal says "Reached" when it held its target, and "Stopped" in every other case: a Weekly or Monthly Goal, or a Goal by a date that its Trip used early.
- Past Goals can't be opened or deleted, and only that brings one back.

## Keep saving

- It is an edit that only accepts a target higher than the old one and than what the Goal holds, with a new date. The amount the user can put in a month stays, so a plan that no longer adds up shows the usual fixes.
- What it needs a month follows the rule of ADR 0026: it is fixed at the start of the month, so money that arrived this month counts toward this month.

## The Trip link

- Only a Goal by a date can be for a Trip: the others have no finish.
- The Goal keeps the link (`forTrip` and `tripId`), not the Trip. With `forTrip` and no `tripId` the Trip isn't created yet. When a linked Trip is deleted, the Goal reads as "Not created yet" again.
- **New Trip** offers every Goal that waits for a Trip, or only the one with the Trip's name when there is one. The Goal is linked when its target was used as the Trip Budget and still is, or when it has the Trip's name. A Trip that merely happens to be created next isn't linked: it can be picked on the Goal.
- The Trip Budget is a copy of the target, in the target's currency. Later changes to the Goal don't change it.

## The start of the Trip

- While a linked Trip is on, Qirsh opens the Use sheet over its tabs, once. It asks for any amount, reached or not, but not for an empty Goal.
- "Not now", or closing the sheet, is remembered in `askedTripId`, which holds the Trip that asked. It travels with a Merge, so a second phone doesn't ask again, and another Trip can still ask.
- After "Not now" the Goal is as it was. Use stays on its screen once it is Reached.

## Storage

Schema 32 adds five columns to `goals`: `reached`, `usedByEntryId`, `forTrip`, `tripId` and `askedTripId`. A Backup carries them, and a Merge takes the newer row as a whole, with one exception: a Goal used or stopped on one phone stays a Past Goal when a later change on the other phone won, as long as its Goal Account is still deleted.

## Limits

- If both phones use the same Goal before they Merge, both Transfers stay. The Goal comes back with a balance below zero, and one of the Transfers has to be deleted by hand. Installments have the same limit (ADR 0044).
- A Trip that is moved to later dates doesn't ask a second time.
