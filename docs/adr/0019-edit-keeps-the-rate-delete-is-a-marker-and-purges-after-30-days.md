# Edit keeps the Day's Rate; delete is a marker for 30 days, then the Entry is purged

**Editing** an Entry writes the new values and a new HLC stamp (ADR 0003, ADR 0009), and rewrites its Legs and Tag links in the same transaction. It **keeps the stored Day's Rate** (ADR 0004) whatever else changes, even the Paid Date or the amount, unless the user types another rate (kind `manual`). An Entry in the Default Currency has no rate and can't be given one. The Account of a single-Leg Entry may change only to one in the same currency, so no new rate is ever needed. A Transfer or Card Payment's amount changes on both Legs together. An Exchange can change its Paid Date and Tags only.

**Deleting** writes the delete marker and a new stamp, as ADR 0009 says: its Legs stop counting at once, and **Undo or Restore** clears the marker with a newer stamp. The stamp's time is when it was deleted, so no extra column is needed.

An Entry deleted more than **30 days** ago is **purged**: the Entry, its Legs and its Tag links are removed from the database. Purging runs each time the app starts. Until then, the "recently deleted" list shows only Entries deleted within the last 30 days, so an expired one is never offered even if the purge hasn't run.

## Consequences

- A purge removes the delete marker too. A phone that was offline for over 30 days and still has the live Entry would bring it back on a Merge. This is accepted for now and is revisited when Merge Import (ADR 0007) lands: the fix is to keep a bare marker (id and stamp) after the purge.
- Restoring an Entry whose Account was deleted in the meantime brings its Legs back into that Account. Nothing checks it yet.
