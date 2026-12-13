# User Categories have a name column; Tags are records; an Entry's Tag links belong to the Entry

A built-in Category has no name of its own: its `built_in` key picks the translated name (ADR 0009). A **user Category** has `built_in` null and a `name` column (schema version 5), so every place that shows a Category asks "built-in key, else name" and never assumes a key. A user Category gets a random UUID v4, like most records.

A **Tag** is a synced record (`tags`: id, HLC stamp, delete marker, name). Its id is derived from its trimmed, lower-cased name (`stableId('tag/work')`), so two phones that each add `work` end up with one Tag after a Merge, the way built-in Categories do (ADR 0009). Adding a Tag that exists returns the existing one. Tags can't be renamed or deleted yet.

An Entry's Tags are rows of `entry_tags` (entry id, tag id). Like Legs (ADR 0009) they are **not records of their own**: no HLC stamp and no delete marker. They are replaced together with their Entry, and share its stamp, so a Merge can't mix Tags from two versions of an Entry.

## Consequences

- Any Entry type can carry Tags, and the Entries list shows them and searches them.
- The schema is version 5 (`onUpgrade` adds `categories.name` and creates the two tables); a test upgrades a version 4 database.
- Changing how a Tag id is derived would split Tags across devices, so the `tag/<lower-cased name>` form is fixed.

## Amended 2026-12-13: everything is editable, ids are only identifiers

The user decided: "everything is editable, use ids as the identifiers." This will be built in the Categories and Tags manage screens (a ticket after the UI pass).

- **Categories, built-in ones included,** can be renamed, recoloured, given another icon, reordered by dragging, and deleted. A built-in Category keeps its fixed id. Its `built_in` key only supplies the translated name until the user renames it. The colour, icon and sort order become synced fields.
- **Tags** get a random UUID v4 for new Tags, and can be renamed, recoloured, reordered and deleted. Tags have a name and a colour only, with **no icon** (user, 2026-12-13, matching the design). The id is never derived from the name again, so a rename never changes identity. Existing `tag/<name>` ids stay valid as plain ids.
- The cost: two phones that each add `work` before a Merge get two Tags. The manage screen will offer to merge duplicates. This replaces "Tags can't be renamed or deleted yet" and the fixed-id consequence above.
- **Deleting a Category** opens a sheet that asks which Category its Entries move to. Other is preselected, and the button is amber, never red. The deleted Category's Category Limit is removed with it. **Deleting a Tag** takes it off its Entries, which stay (user, 2026-12-13).
