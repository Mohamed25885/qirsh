# The Number format is a Device preference, and the parser follows it

**Status:** accepted (2026-12-19), amended the same day. Built in #61. It changes the parse rule set in #2.

- **Three values.** Settings → This phone has a Number format: **Default**, **1,000.50** and **1.000,50**, stored as `standard`, `comma` and `dot` under the key `numberMarks`.
  - **Default** lets each currency write numbers its own way. Most write `1,000.50`; EUR, IDR, VND, TRY, BRL, ARS, CLP, COP and DKK write `1.000,50`. It is one small table in the domain layer (`NumberMarks.resolve`), comma style for any currency not in it. EUR differs by country (Spain and Germany use the dot style, France a space), so the table picks the most common style; that limit is noted as a `shortcut:` there.
  - **1,000.50** forces the comma style for every currency; **1.000,50** forces the dot style for every currency.
  - The first version of this ADR made Default the same as "," for every currency. The user then asked for the currency's own habit; the stored values did not change.
- **A Device preference, not synced.** It describes how one phone reads and writes numbers, like the digits and the language (ADR 0011). It never enters the settings record or a Backup.
- **The style is resolved from the setting and the money's own currency.** Display, typing and reading all do it, so an EUR field and an EGP field on one form can differ. The language does not matter: Arabic shows `1,000.50` for EGP, with Arabic-Indic digits only if the Digits setting says so (ADR 0010).
- **The parser follows it.** `Money.tryParse` takes the setting and the currency. In the comma style a `.` is the only decimal point and a comma only groups thousands (the rule from #2); in the dot style it is the other way round. So `1.000` is one thousand in EUR under Default and one (or, for a currency with two decimals, nothing valid) in EGP, and one thousand under "1.000,50" for every currency; tests say so. The Arabic `٫` (decimal) and `٬` (thousands) mean the same under every style.
- **Quick entry** reads the amount in the style of the currency the line names by a code or symbol, else of the currency of where the user is (ADR 0012), else of the Default Currency. If a line in a dot-style currency cannot be read that way under Default, it is read once more in the comma style, so `12.5 pho` (shorthand) keeps working. A forced format is never second-guessed.
- **The same marks in fields.** One `MoneyInputFormatter` groups the whole part as the user types in every money field (the Add Entry amount, fee and received fields, the Account forms, the Recurring Rule, the real-amount dialog). The cursor stays between the same digits, the decimal part is never grouped, Arabic-Indic digits stay Arabic-Indic, and a typed group mark is ignored. A paste with two kinds of mark reads the last as the decimal; one mark repeated groups. A field is filled with the grouped amount in its currency's style.
- **A currency change re-renders the field.** When a form's currency changes, `AmountRestyler` keeps the typed value and writes it again in the new currency's style (EUR `1.234,50` becomes EGP `1,234.50`) and the formatter reads the new style from then on.
- **Display.** `moneyParts` writes the marks itself instead of asking the locale, so the output does not depend on the language.

## Alternatives not taken

- **Follow the phone's locale.** It would change what Backup shows and depends on the language, not the currency.
- **A single global "current marks" variable in `Money`.** It would have saved passing the format around, but a parser that reads hidden state is hard to test and wrong in the first frame of a screen.
