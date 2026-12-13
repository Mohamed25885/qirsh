# User Categories have a name column; Tags are records; an Entry's Tag links belong to the Entry

A built-in Category has no name of its own: its `built_in` key picks the translated name (ADR 0009). A **user Category** has `built_in` null and a `name` column (schema version 5), so every place that shows a Category asks "built-in key, else name" and never assumes a key. A user Category gets a random UUID v4, like most records.

A **Tag** is a synced record (`tags`: id, HLC stamp, delete marker, name). Its id is derived from its trimmed, lower-cased name (`stableId('tag/work')`), so two phones that each add `work` end up with one Tag after a Merge, the way built-in Categories do (ADR 0009). Adding a Tag that exists returns the existing one. Tags can't be renamed or deleted yet.

An Entry's Tags are rows of `entry_tags` (entry id, tag id). Like Legs (ADR 0009) they are **not records of their own**: no HLC stamp and no delete marker. They are replaced together with their Entry, and share its stamp, so a Merge can't mix Tags from two versions of an Entry.

## Consequences

- Any Entry type can carry Tags, and the Entries list shows them and searches them.
- The schema is version 5 (`onUpgrade` adds `categories.name` and creates the two tables); a test upgrades a version 4 database.
- Changing how a Tag id is derived would split Tags across devices, so the `tag/<lower-cased name>` form is fixed.
