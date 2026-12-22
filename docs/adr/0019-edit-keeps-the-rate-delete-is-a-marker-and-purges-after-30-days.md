# Edit keeps the Day's Rate; delete is a marker for 30 days, then the Entry is purged

**Editing** an Entry writes the new values and a new HLC stamp (ADR 0003, ADR 0009), and rewrites its Legs and Tag links in the same transaction. It **keeps the stored Day's Rate** (ADR 0004) whatever else changes, even the Paid Date or the amount, unless the user types another rate (kind `manual`). An Entry in the Default Currency has no rate and can't be given one. The Account of a single-Leg Entry may change only to one in the same currency, so no new rate is ever needed. A Transfer or Card Payment's amount changes on both Legs together. An Exchange can change its Paid Date and Tags only.

**Deleting** writes the delete marker and a new stamp, as ADR 0009 says: its Legs stop counting at once, and **Undo or Restore** clears the marker with a newer stamp. The stamp's time is when it was deleted, so no extra column is needed.

An Entry deleted more than **30 days** ago is **purged**: its Legs, Tag links and values are removed from the database, but a bare **Delete Marker** stays in its own table (`delete_markers`, schema v6): the id, the last HLC stamp and `deleted`, nothing else. This keeps ADR 0003 and ADR 0009 true: a delete is never forgotten, so Merge (ADR 0007) can still pass it on, and a phone that was offline for over 30 days and still has the live Entry can't bring it back. Purging runs each time the app starts. Until then, the "recently deleted" list shows only Entries deleted within the last 30 days, so an expired one is never offered even if the purge hasn't run.

## Consequences

- Delete Markers are tiny and are kept for good. Dropping old ones is a later decision, and needs every phone to have merged first.
- Restore is refused when any Account of the Entry (either side of a Transfer too) was deleted in the meantime, and the app says why. The user can't restore it into an Account that is gone. An Account that came back because the delete left money in it (ADR 0015) isn't gone, so Undo works.
- The Trip filter on the Entries tab arrives with Trips (#12).
