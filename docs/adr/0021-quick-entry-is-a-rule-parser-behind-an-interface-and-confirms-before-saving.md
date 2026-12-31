# Quick entry is a rule parser behind an interface, and confirms before saving

**Amended 2026-12-19:** in v2 the rules are replaced by an on-device Reading Model, with no rule fallback (ADR 0031). Thousands Shorthand, the Number format, Arabic-Indic digits and Category rules stay as code applied to what the model returns. v1 keeps everything below.

**Amended 2026-12-31 by ADR 0067 (not built yet):** a line typed without opening Qirsh becomes a Pending Entry, and one that can't be read is kept.

Quick entry turns one typed line (`150k pho cash`, `20 usd taxi 4521`, `٨٥ قهوة كاش`) into a draft Expense. **The parser is deterministic rules in `domain/`, not a model.** We chose regex-style rules over a small language model because they are free, offline, instant, explainable and testable with a table of inputs; a model would add size, latency and answers that change between runs. A built-in phone model can replace the rules in v2, because everything reads the parser through one interface, `QuickEntryParser`, and nothing else touches the rules.

**Nothing is guessed.** A line the parser can't read in one clear way (no amount, two amounts, two currencies, an Account that doesn't hold the currency, two Accounts, an unreadable number) gives null, and the user sees "couldn't read that". An unknown word is not an error: the Category falls back to Other.

**Reading rules.** The amount is the first number; `k` and `m` multiply by a thousand and a million; the number itself is read by `Money.tryParse`, so Arabic-Indic digits and the marks `٫` `٬` work. A currency is a code or symbol next to the amount (`20 usd`, `usd 20`, `$20`); a word that is also a code (`cup`, `try`) counts only in capitals. A currency is otherwise the Account's, otherwise the Default Currency. An Account is its name, or the last 4 digits of one of its Debit Cards, and `cash` means the Cash Wallet of the amount's currency. `yesterday`, `today` and their Arabic words set the Paid Date. The Category is chosen by the user's corrections first, then by built-in keywords in English and Arabic.

**Thousands Shorthand** applies to a bare number below 10,000 only (`150` is 150,000, `150k` is still 150,000, and `60000` is 60,000: since #21 it applies in Vietnam without typing "vnd", and nobody means 60 million by that). It is on for VND and IDR. There is no screen to change it yet; the parser takes the set of currencies from its context.

**Where a parsed line goes.** It opens a quick confirm screen, and only Save writes a Confirmed Expense. It is not Pending: Pending is for Entries Qirsh creates or imports by itself (GLOSSARY), and this one is typed and confirmed by the user in the same moment. Cancelling saves nothing. Share-to-Qirsh and paste (#9) will feed the same parser but save as Pending, so that is where the Inbox seam is.

**Corrections are remembered.** When the user changes the suggested Category on the confirm screen, the keyword that chose it is stored in `category_rules` (keyword, Category). The next line with that keyword suggests the corrected Category. A rule's id comes from its keyword, like a Tag (ADR 0018), so two phones teaching the same word make one record and a Merge keeps the newer. A correction is only remembered under one keyword per line: the word that chose the Category, or else the first word nothing recognised.

**The rule id format is frozen once shipped.** A rule's id is `uuidv5(namespace, 'categoryRule/<keyword>')`, where `<keyword>` is the keyword after `normaliseKeyword` (lower case, no Arabic diacritics, one spelling of the letters Arabic writers mix up). The repository normalises it, so every caller makes the same id; changing the id format or the normalisation after release would split one rule into two on different phones.

## Consequences

- Schema version 8 adds `category_rules`, with a migration.
- A rule whose Category was deleted is ignored when parsing.
- An amount in another currency than the chosen bank or credit Account is converted into the Account's currency (ADR 0025; it was refused until #33); a bare foreign amount goes to the Cash Wallet of that currency, created on first use.
- The confirm screen shows the Day's Rate row of a foreign-currency Expense, the same row and rate dialog as the Add Entry form, so a rate can be typed when none is found (ADR 0017): the user is never blocked.
- A line that puts an amount in another currency than its bank or credit Account opens the confirm screen with the conversion and the foreign transaction fee field (ADR 0025).
