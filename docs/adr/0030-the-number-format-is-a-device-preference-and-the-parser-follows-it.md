# The Number format is a Device preference, and the parser follows it

**Status:** accepted (2026-12-19). Built in #61. It changes the parse rule set in #2.

- **Three values, kept apart.** Settings → This phone has a Number format: **Default**, **","** and **"."**. Default and "," both write `1,000.50` and read it the same way today, but they are stored as different values (`standard`, `comma`, `dot` under the key `numberMarks`), so the default can change later without moving anyone who chose "," on purpose. "." swaps both marks: `1.000,50`.
- **A Device preference, not synced.** It describes how one phone reads and writes numbers, like the digits and the language (ADR 0011). It never enters the settings record or a Backup.
- **The same for every currency.** No currency changes the marks. The language doesn't either: Arabic shows `1,000.50` under Default, with Arabic-Indic digits only if the Digits setting says so (ADR 0010).
- **The parser follows it.** `Money.tryParse` and the quick-entry parser take the format. Under Default and "," a `.` is the only decimal point and a comma only groups thousands (the rule from #2). Under "." it is the other way round. So `1.000` is one thousand under "." and one (or, for a currency with two decimals, nothing valid) under the other two; a test says so. The Arabic `٫` (decimal) and `٬` (thousands) mean the same under every format.
- **The same marks in fields.** One `MoneyInputFormatter` groups the whole part as the user types in every money field (the Add Entry amount, fee and received fields, the Account forms, the Recurring Rule, the real-amount dialog). The cursor stays between the same digits, the decimal part is never grouped, Arabic-Indic digits stay Arabic-Indic, and a typed group mark is ignored. A field is filled with the grouped amount in the phone's marks, and its text is read back with the same format.
- **Display.** `moneyParts` writes the marks itself instead of asking the locale, so the output no longer depends on the language.

## Alternatives not taken

- **Follow the phone's locale.** The user wanted one rule for every currency and a way to choose it, and a locale's marks would change what Backup shows.
- **A single global "current marks" variable in `Money`.** It would have saved passing the format around, but a parser that reads hidden state is hard to test and wrong in the first frame of a screen.
