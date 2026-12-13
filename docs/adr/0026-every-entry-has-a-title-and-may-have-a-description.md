# Every Entry has a Title and may have a Description

**Status:** accepted (2026-12-13). Built in #36.

Until now an Entry was named only by its Category, type and Tags. The user decided every Entry gets a **Title** (required) and a **Description** (optional, several lines).

- Both are columns of the Entry, so they sync with it (ADR 0003). An edit changes them and stamps a new HLC (ADR 0019). A blank Description is stored as null.
- **Required means enforced twice.** The Add, Edit and quick-entry confirm forms show a plain message ("Enter a title"), and `EntriesRepository` throws `ArgumentError` on an empty (or blank) Title, on every `log...` method and on `update`. A Title is trimmed on save.
- **The app's own Entries get a default Title, so nothing is ever blocked** (ADR 0021, 0022, 0023):
  - quick entry and imports: the words typed besides the amount, currency, Account tokens and date, as typed (`ParsedExpense.title`); with none, the Category's name;
  - a Recurring occurrence: the rule's name;
  - an Exchange left untitled and its Fee Entry: their kind, translated ("Exchange", "Fee"). The Fee is saved by the repository, so the form passes `feeTitle` and `logExchange` refuses a Fee without one.
- **Rows show the Title.** The Entries list, Home, the Inbox and Recently deleted use it. The Category is still the row's icon, and search still matches the Category, Tags and Account names as well as the Title and Description.
- **Migration (schema 11).** Each existing Entry gets its Category's name (a built-in Category's English name, or the user's own name), else its type's name ("Income", "Card Payment"). The stamp is left alone: every phone derives the same text, so it is not an edit.

## Why

A Category and a type say what kind of thing was bought, not which one. A short Title ("Birthday cake") is what the user looks for.

## Consequences

- // shortcut: migrated Titles are English, as the database layer has no translations. They are plain text the user can edit.
- Existing rows show their Category name again until edited, so the list looks as before.
- Calls to `log...` need a `title`.
