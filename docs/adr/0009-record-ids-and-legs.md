# Records each device creates on its own get the same id everywhere; legs belong to their Entry

Most records get a random UUID v4 (ADR 0003). Some records are created by every device on its own: the settings record, the built-in Categories, and the one Cash Wallet per currency. With random ids, a Merge of two phones would see two Cash Wallets in EGP and two "Food" Categories. So these records get a UUID v5 derived from a fixed Qirsh namespace and a name (`settings`, `category/food`, `cash-wallet/EGP`), the same on every device, and Merge sees one record. Built-in Categories are seeded with the oldest possible HLC stamp, so any change the user makes wins.

Legs (ADR 0005) are not records of their own. They have a UUID, but no HLC stamp or delete marker: they share their Entry's, and are written and merged together with it. We chose this because Conflicts are settled for the whole record (ADR 0007), and an Entry whose legs merged separately could end up with legs from two versions.

## Consequences

- Creating a Cash Wallet that already exists does nothing, so it is safe to call whenever a currency is first used.
- Changing a stable name (such as `cash-wallet/EGP`) or the namespace would split records across devices, so they are fixed for good.
- A Paid Date is stored as `yyyy-mm-dd` text: a calendar day, not an instant, so it doesn't shift with time zones.
