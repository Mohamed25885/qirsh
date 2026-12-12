# A pure-Dart domain layer, with Riverpod watching drift

The app has four layers: `domain/` (pure Dart, no Flutter or database imports: Money, Entry, the ledger, the Trip budget, Coverage, installment maths, the quick-entry parser), `data/` (drift tables, repositories, the rate source), `features/` (one folder per screen area, each holding its Riverpod providers and widgets), and `core/` (crypto, notifications, localisation, theme). Providers read repositories directly, and repositories expose drift's live queries, so every screen updates on its own when the data changes. We chose this over a full clean architecture, with use-case classes and mappers between every layer, because Qirsh is built by one developer and that ceremony would roughly double the file count for no gain. The rules that matter live in `domain/`, where they're cheapest to test.

## Consequences

- `domain/` must never import Flutter, drift or Riverpod.
- Riverpod is new to the user, so code should favour the plain, documented Riverpod patterns over clever ones.
- The repository providers, and the shared database, clock and HLC providers, live together in `data/providers.dart`. Each feature keeps only its own providers (the live queries its screens watch) in its folder.
