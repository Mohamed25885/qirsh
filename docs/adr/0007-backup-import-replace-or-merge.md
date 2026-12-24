# Importing a Backup can replace or merge, and devices are peers

Importing a Backup offers two choices. **Replace** wipes this device's data and restores the Backup, after a clear warning. **Merge** combines the Backup with this device's data record by record, using the same rule v3 sync will use: the newer change of each record wins, judged by its hybrid logical clock, and a delete marker counts as a change. No device is the main one: two phones of the same person are equals. We chose this over a one-way restore because the user moves between devices, and merging now uses the sync-ready data from ADR 0003, so v3 sync becomes automatic merging rather than a new model.

## Conflict resolution is a setting

A **Conflict** is a record changed on both devices since they last merged. A general setting decides what happens:
- **Newer wins** (the default): the newer version of the whole record is kept automatically.
- **Ask me**: each Conflict goes to a review list showing both versions side by side, and the user picks one. Until then, this device's version stays in place and is flagged.

Conflicts are always resolved for the whole record, never field by field. The setting applies to Merge Import now and to sync in v3, which is the same merge done automatically. (Amended 2026-12-24: sync runs when the user asks, ADR 0064.)
