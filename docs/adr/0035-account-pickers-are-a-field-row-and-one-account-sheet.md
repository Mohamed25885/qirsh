# Account pickers are an AccountFieldRow and one AccountSheet, not chips

**Status:** accepted (2026-12-20), for #89. Designs: canvas row 20, `docs/design/screens/<page>/20-account-picker-sheet-89`.

The Account chips that picked an Account on a form are replaced by one pattern: an **AccountFieldRow** on the form and an **AccountSheet** bottom sheet.

- **AccountFieldRow**: an UPPERCASE caption ("ACCOUNT", "FROM", "TO") over a 52-high outlined (radius 12) field. It holds the Account's icon in primary, its name (16, w600, one line), its balance muted at 13 ("owed" on a Credit Card) and a chevron that mirrors in Arabic. An Account below zero shows the amber warning icon in place of the account icon. The **External variant** shows the globe icon, "External" and "Outside your Accounts", with no balance.
- **AccountSheet**: the one Account picker, a QirshSheet titled **Account**. Rows are grouped in a fixed order — **Cash Wallets**, **Bank Accounts**, **Credit Cards** — with empty groups left out. A row is a 36 icon tile (radius 12, primary at 13%), the name (16, w600), a balance at 14 ("owed" on a Credit Card) and a 20 check in primary on the picked one (a 20 space otherwise); the picked row fills with secondaryContainer. The **External** row (globe icon, "External" 16 w600, a muted 12 "Money from or to outside your Accounts", no balance) sits first, above a 1px divider, only on the sides of a Transfer or Exchange that allow External. An Account that can't be picked is **dimmed to 40%, never hidden**; the other side of a Transfer reads "Already the From side" (or "the To side"). Picking closes the sheet and returns the Account's id, or an empty string for External; closing any other way changes nothing. There is no search and no inline Add Account.
- **Where**: Add and Edit Expense (Account), Transfer and Exchange From/To, and the Recurring Rule form. Debit Card chips stay chips under the Account field on Add and Edit Expense. Home's Account chips (a display, not a picker) and the Entries filter chips stay as they are.
- A Cash Wallet with no title reads **Cash** on both (its title arrives with #90).

## Why

More Accounts are coming: #90 adds several Cash Wallets per currency, and #11 and Bill Split add Account pickers. A sideways chip row stops showing the list at a glance, and the currently picked Account was not clear enough. One pattern for every picker avoids two Account pickers in the app. The sheet shows balances and the whole list grouped by kind, and dimming an ineligible Account explains why it can't be picked instead of hiding it.

## Alternatives not taken

- **Keep the chips.** They are cramped with several Accounts, and the picked one is one chip among many.
- **Keep chips on some forms and the sheet on others.** That leaves two Account pickers.
- **Hide an Account that can't be picked.** The user would wonder where it went.
- **Add a search field to the sheet.** The list is short and grouped, and it was not designed.
