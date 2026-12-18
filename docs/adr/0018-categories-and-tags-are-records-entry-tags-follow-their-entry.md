# User Categories have a name column; Tags are records; an Entry's Tag links belong to the Entry

A built-in Category has no name of its own: its `built_in` key picks the translated name (ADR 0009). A **user Category** has `built_in` null and a `name` column (schema version 5), so every place that shows a Category asks "built-in key, else name" and never assumes a key. A user Category gets a random UUID v4, like most records.

A **Tag** is a synced record (`tags`: id, HLC stamp, delete marker, name). Its id is derived from its trimmed, lower-cased name (`stableId('tag/work')`), so two phones that each add `work` end up with one Tag after a Merge, the way built-in Categories do (ADR 0009). Adding a Tag that exists returns the existing one; names match after trimming, collapsing whitespace and ignoring case. Tags can't be renamed or deleted yet.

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

## Amended 2026-12-13: what is synced, and how stamps work for these records

- **Colour, icon and sort order are synced fields** of a Category, and colour and sort order of a Tag, like the name. Changing any of them stamps the record with a new HLC, so a Merge keeps the newest change as a whole record. The order is one number per record, so two phones that reorder differently end with the newer phone's order for the rows it moved.
- **The v12 migration gives every user Category and every Tag a fresh stamp**, while built-in Categories keep their old one. Before v12 a user Category or Tag has no order, so each phone works out its own, by name. If the stamps were left alone, an older phone's guess could win a Merge over a phone that has since been reordered by hand. A fresh stamp means the phone that migrated last has the newest order, and the newest migration wins. Built-in Categories have the same order on every phone (their seeded place), so they keep their stamp and an edit the user made earlier is not overwritten.
- **A bulk change stamps all the rows it touches with one HLC, taken inside a single transaction.** That covers deleting a Category and moving its Entries, rules and Recurring Rules, taking a Tag off its Entries, and merging two Tags. This is safe because Merge compares each record on its own: the shared stamp doesn't tie the rows together, and every row ends up with the same or a newer stamp than before. The Category or Tag itself gets a later stamp of its own for the delete marker.
