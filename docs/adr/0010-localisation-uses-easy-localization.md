# Localisation uses easy_localization instead of gen-l10n

Translations live in JSON files under `assets/translations/` (`en.json`, `ar.json`) and are read through the `easy_localization` package, not Flutter's gen-l10n with ARB files. This replaces the spec's "Flutter's gen-l10n" line. We chose it because the user prefers it.

## Consequences

- Keys are strings (`context.tr('amount')`), so a typo isn't a compile error. A test checks that `en.json` and `ar.json` have the same keys, and the Arabic widget test checks that real Arabic text shows.
- The chosen language is a device preference (ADR 0011): easy_localization saves it on the phone (`saveLocale: true`), never in the synced database. Before one is picked, the app follows the phone's language.
- With Flutter 3.50, Material lives in `material_ui`. easy_localization only supplies the Material strings of `package:flutter/material`, so the app adds `material_ui`'s `GlobalMaterialLocalizations.delegates` ahead of easy_localization's.
- Text direction follows the locale: Arabic makes every screen right-to-left.
