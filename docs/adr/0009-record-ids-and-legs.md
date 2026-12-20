# Records each device creates on its own get the same id everywhere; legs belong to their Entry

Most records get a random UUID v4 (ADR 0003). Some records are created by every device on its own: the settings record, the built-in Categories, and the default Cash Wallet per currency (ADR 0036). With random ids, a Merge of two phones would see two auto-created Cash Wallets in EGP and two "Food" Categories. So these records get a UUID v5 derived from a fixed Qirsh namespace and a name (`settings`, `category/food`, `cash-wallet/EGP`), the same on every device, and Merge sees one record. Built-in Categories are seeded with the oldest possible HLC stamp, so any change the user makes wins.

Legs (ADR 0005) are not records of their own. They have a UUID, but no HLC stamp or delete marker: they share their Entry's, and are written and merged together with it. We chose this because Conflicts are settled for the whole record (ADR 0007), and an Entry whose legs merged separately could end up with legs from two versions.

## Consequences

- Amended by ADR 0036: a currency may have several Cash Wallets, but only the auto-created default keeps the stable id `cash-wallet/<currency>`; a wallet the user adds gets a random UUID. Creating the default when a live one exists does nothing; a deleted stable-id marker is revived when no wallet remains.
- Changing a stable name (such as `cash-wallet/EGP`) or the namespace would split records across devices, so they are fixed for good.
- A Paid Date is stored as `yyyy-mm-dd` text: a calendar day, not an instant, so it doesn't shift with time zones.

## Formats

These are stored on every phone and compared across phones, so they are fixed:

- **Qirsh UUID v5 namespace:** `2d7e8c34-c7f5-4e4c-af60-909a81bf70cd`. A stable id is `uuidv5(namespace, name)`; for example `category/food` is `385f3b6f-70c9-536a-8bd7-f2f08701d45f`. The name formats are frozen too once shipped, for example `categoryRule/<keyword>` with the keyword normalised (ADR 0021).
- **HLC stamp text:** `<UTC time, ISO 8601 with milliseconds>-<counter, 4 lowercase hex digits>-<node id>`, for example `2026-12-12T09:00:00.000Z-0001-<node>`. The node id is the phone's own UUID, kept with the database key (ADR 0008). Stamps are compared as plain text: the fixed-width time and counter make text order the same as time order, and the node id breaks ties between phones. The seed stamp for built-in records is `1970-01-01T00:00:00.000Z-0000-seed`.
