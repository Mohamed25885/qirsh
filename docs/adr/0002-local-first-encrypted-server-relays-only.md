# Local-first, encrypted on the device; the server only relays

All user data lives in an encrypted database on the device, which is the single source of truth. Every screen reads from it and every action writes to it, with no network needed. The backend never stores or sees anything it can read, and **v1 has no backend at all**. From v3, a backend relays encrypted sync blobs between a user's devices and does nothing else. Device pairing uses a QR code with a key exchange, and Backups are protected by the Passphrase and a Recovery Code. We chose this over a normal server-side account because a money tracker holds sensitive data and the user wants no server to trust. The trade-off is real: if every device is lost and both the Passphrase and the Recovery Code are forgotten, the data is gone for good.

**Amended 2026-12-24 (ADR 0064):** v3 has no relay. The phones sync directly over the network they share.

## Considered Options

- A Laravel or Supabase backend storing data server-side: rejected because it would store the user's money data on a server.
- A Cloudflare Worker caching exchange rates in v1: dropped. The chosen rate source (fawazahmed0/exchange-api) is free static JSON on a CDN, with no API key, rates for past dates, and a CC0 licence. A proxy in front of it adds nothing (see docs/research/0001-open-facts.md).

## Consequences

- The app fetches rates directly from fawazahmed0/exchange-api, falls back to Frankfurter, and stores every rate it fetches in the local database. With no network it uses the last stored rate, marked stale, or one the user enters.
- The rate source sits behind one interface, so a Worker can be slotted in later without touching callers.
- ~~The v3 sync relay will be a Cloudflare Worker with R2 (it fits the free tier). It will hold no user accounts.~~ Replaced by ADR 0064.
- Use only standard, well-tested crypto (libsodium via `sodium`, Argon2id, X25519). Never write our own.
