# Device preferences stay on the phone; money settings sync

Settings come in two kinds. **Money settings**, such as the Default Currency, describe the user's data, so they live in the synced settings record (ADR 0009) and travel with a Backup and a Merge. **Device preferences**, such as the language and, later, the App Lock, describe one phone, so they are kept on that phone and never enter the database. We chose this because the user may run one phone in Arabic and another in English, and a Merge must not switch either.

## Consequences

- The language is saved by easy_localization in the phone's local preferences (`shared_preferences`), not in `AppSettings`. Onboarding saves it as soon as the user picks it, and again when they tap Start, so it stays fixed even if the phone's language changes later.
- `AppSettings` has no language column, and a test checks this.
- The digits setting (Western, the default, or Arabic-Indic) is a device preference too, saved in `shared_preferences` next to the language.
- A new setting must be classed as one or the other before it is added. Secrets for a device preference (such as an App Lock PIN) belong in the Keystore or Keychain, not in plain preferences.

## Amended 2026-12-13: where the Settings screen's rows belong

The user decided that **Location-Based Currency** (suggesting the local currency from the phone's network country, ADR 0012) is a **Money setting**. It is synced, so turning it on or off on one phone applies to all of them. Language, digits, theme (System / Dark / Light) and reminders stay **Device preferences**.
- The settings record has a `location_based_currency` column (schema v13). The column is off by default, for phones set up before #21; onboarding turns it on (ADR 0012).
- The theme (System, Dark or Light) is saved in `shared_preferences` under `themeMode`, and whether Reminders are on under `remindersEnabled` (on by default), next to the language and digits.
- Changing the Default Currency (Settings, #39) creates that currency's Cash Wallet if it is missing and leaves the old wallet and every Entry's stored rate alone (ADR 0004). The Display Currency must differ from the Default Currency, so one equal to the new Default Currency is cleared. The settings record (new Default Currency and cleared Display Currency) is written once, with one HLC stamp, in the same transaction as the Cash Wallet, so a Merge never sees one change without the other.

## Amended 2026-12-22: the conflict setting

What a Merge does with a Conflict (Newer wins or Ask me) is a **Device preference**, saved under `conflictPolicy`. It says how this phone imports, so an import must not change it (ADR 0044).

## Amended 2026-12-22: the upcoming Trip's card

Whether Home shows the card for the next Trip ("Vietnam starts in 3 days") is a **Device preference**, saved under `upcomingTripCard` and on by default (#131). It says what one phone's Home looks like and changes nothing about the Trip. The active Trip's card and the one for a Trip that is over with cash left have no switch: they lead to something the user has to do.

## Amended 2026-12-31: the Inbox Reminders

The time and the switch of each of the two Inbox Reminders (ADR 0067) are **Device preferences**, saved under `inboxEvening` and `inboxMorning` ("21:00", or "21:00 off"). Both are on until changed, and silent while Reminders are off.
