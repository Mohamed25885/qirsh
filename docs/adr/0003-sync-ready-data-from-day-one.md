# Data is ready for sync from day one, before sync exists

Sync between devices ships in v3, but every record carries what sync needs from v1 onward: a random UUID (no auto-increment IDs), a hybrid logical clock timestamp, and deletes kept as markers rather than rows removed. Conflicts will be settled per record, last write wins. Adding these later would mean migrating every table and every existing ID on users' phones. Adding them now costs almost nothing, and the delete markers give v1 its "recently deleted, undo for 30 days" feature.
