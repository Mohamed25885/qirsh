# Qirsh screen designs

Exported from the live design canvases. Rows 01–22 and the logo page (2026-12-20): https://claude.ai/artifact/TZv1YkLoAu9WLwUqchtjKc. Rows 23–29, Saving Goals (2026-12-22): https://claude.ai/artifact/TjTye1rQJdrJLgkQWUrLG7. Rows 30–34, Sync (2026-12-25): https://claude.ai/artifact/ARC1PNRgNw1jrpUyGWq2x1

This folder is the source of truth for how every screen looks. Build UI to match these pictures and `docs/design/theme.md`. If a picture and theme.md disagree, theme.md wins; raise it in the PR.

## How the folder is laid out

- `<page>/<NN-row>/<Board>.png`: one picture per screen, at 2× (a 390 pt wide phone is 780 px).
- Pages: `dark-en` and `light-en` (English, left to right), `dark-ar` and `light-ar` (Arabic, right to left), `logo` (Ledger Q concepts and the splash).
- File suffixes: none = dark English, `_light`, `_ar`, `_ar_light`. The same board name in all four pages is the same screen.
- `Qirsh screens for the open tickets - <page>.html`: a gallery page per variant. Open it in a browser to scroll every screen in order. `Logo and splash.html` does the same for the logo page.
- `source/`: the canvas `.dc.html` source of each board, kept for reference (exact spacing, colours, copy). They need the canvas runtime to render; use the PNGs to look.
- `sync-copy.json`: every new Sync string as key → English and Arabic, ready for `en.json` and `ar.json`.
- Amber numbered callouts and amber outlines are canvas annotations, not UI.

## Where to start

1. Row 19, **Ways in to the new features**: `NavMap` says how each new feature is reached. `HomeEntry`, `AddMenu`, `SettingsV2` and `AccountsPlans` show those entry points. The bottom nav keeps its 4 tabs.
2. Rows 18, 22, 29 and 34, **Theme additions**: new tokens, components and rules that must land in theme.md first.
3. Rows 08–09, **Components**: build these shared widgets before the screens that use them.
4. Then the ticket rows (the issue numbers are in each row title). Rows 23–28 are **Saving Goals** (#72–#76, v2): read `GoalRules` (row 29) first, it has the sums behind every Goal number. Newest: rows 30–33, **Sync** (#168, #169, v3): read `SyncFlow` (row 30) first, it says which phone shows which screen.

## Every screen

### 01-onboarding · Onboarding

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **Onboarding1**: Onboarding 1: welcome and language | [png](dark-en/01-onboarding/Onboarding1.png) | [png](light-en/01-onboarding/Onboarding1_light.png) | [png](dark-ar/01-onboarding/Onboarding1_ar.png) | [png](light-ar/01-onboarding/Onboarding1_ar_light.png) |
| **Onboarding2**: Onboarding 2: Default Currency and digits | [png](dark-en/01-onboarding/Onboarding2.png) | [png](light-en/01-onboarding/Onboarding2_light.png) | [png](dark-ar/01-onboarding/Onboarding2_ar.png) | [png](light-ar/01-onboarding/Onboarding2_ar_light.png) |
| **Onboarding3**: Onboarding 3: App Lock, suggested, never forced (#17) | [png](dark-en/01-onboarding/Onboarding3.png) | [png](light-en/01-onboarding/Onboarding3_light.png) | [png](dark-ar/01-onboarding/Onboarding3_ar.png) | [png](light-ar/01-onboarding/Onboarding3_ar_light.png) |

### 02-home-and-money · Home and money

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **Main**: Home · Monthly Budget and Category Limits (#15, #12) | [png](dark-en/02-home-and-money/Main.png) | [png](light-en/02-home-and-money/Main_light.png) | [png](dark-ar/02-home-and-money/Main_ar.png) | [png](light-ar/02-home-and-money/Main_ar_light.png) |
| **ForeignSpend**: Add Expense: foreign spend, fee, Local Time, location currency (#33, #20, #21) | [png](dark-en/02-home-and-money/ForeignSpend.png) | [png](light-en/02-home-and-money/ForeignSpend_light.png) | [png](dark-ar/02-home-and-money/ForeignSpend_ar.png) | [png](light-ar/02-home-and-money/ForeignSpend_ar_light.png) |
| **Installment**: Installment Plan with True Cost (#11) | [png](dark-en/02-home-and-money/Installment.png) | [png](light-en/02-home-and-money/Installment_light.png) | [png](dark-ar/02-home-and-money/Installment_ar.png) | [png](light-ar/02-home-and-money/Installment_ar_light.png) |
| **Reports**: Reports (#16) | [png](dark-en/02-home-and-money/Reports.png) | [png](light-en/02-home-and-money/Reports_light.png) | [png](dark-ar/02-home-and-money/Reports_ar.png) | [png](light-ar/02-home-and-money/Reports_ar_light.png) |

### 03-trips · Trips

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **NewTrip**: New Trip (#12) | [png](dark-en/03-trips/NewTrip.png) | [png](light-en/03-trips/NewTrip_light.png) | [png](dark-ar/03-trips/NewTrip_ar.png) | [png](light-ar/03-trips/NewTrip_ar_light.png) |
| **Trip**: Trip Mode (#13) · Tweaks: over budget | [png](dark-en/03-trips/Trip.png) | [png](light-en/03-trips/Trip_light.png) | [png](dark-ar/03-trips/Trip_ar.png) | [png](light-ar/03-trips/Trip_ar_light.png) |
| **EndTrip**: End trip: leftover cash (#14) | [png](dark-en/03-trips/EndTrip.png) | [png](light-en/03-trips/EndTrip_light.png) | [png](dark-ar/03-trips/EndTrip_ar.png) | [png](light-ar/03-trips/EndTrip_ar_light.png) |
| **PastTrip**: Past Trip summary (#14) | [png](dark-en/03-trips/PastTrip.png) | [png](light-en/03-trips/PastTrip_light.png) | [png](dark-ar/03-trips/PastTrip_ar.png) | [png](light-ar/03-trips/PastTrip_ar_light.png) |

### 04-security-and-backup · Security and backup

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **Security**: Settings: Security and backup (#17, #18, #19) | [png](dark-en/04-security-and-backup/Security.png) | [png](light-en/04-security-and-backup/Security_light.png) | [png](dark-ar/04-security-and-backup/Security_ar.png) | [png](light-ar/04-security-and-backup/Security_ar_light.png) |
| **AppLock**: App Lock (#17) | [png](dark-en/04-security-and-backup/AppLock.png) | [png](light-en/04-security-and-backup/AppLock_light.png) | [png](dark-ar/04-security-and-backup/AppLock_ar.png) | [png](light-ar/04-security-and-backup/AppLock_ar_light.png) |
| **RecoveryCode**: Recovery Code after first export (#18) | [png](dark-en/04-security-and-backup/RecoveryCode.png) | [png](light-en/04-security-and-backup/RecoveryCode_light.png) | [png](dark-ar/04-security-and-backup/RecoveryCode_ar.png) | [png](light-ar/04-security-and-backup/RecoveryCode_ar_light.png) |
| **ReplaceImport**: Replace Import warning (#18) | [png](dark-en/04-security-and-backup/ReplaceImport.png) | [png](light-en/04-security-and-backup/ReplaceImport_light.png) | [png](dark-ar/04-security-and-backup/ReplaceImport_ar.png) | [png](light-ar/04-security-and-backup/ReplaceImport_ar_light.png) |
| **Conflicts**: Merge Import Conflicts, Ask me (#19) | [png](dark-en/04-security-and-backup/Conflicts.png) | [png](light-en/04-security-and-backup/Conflicts_light.png) | [png](dark-ar/04-security-and-backup/Conflicts_ar.png) | [png](light-ar/04-security-and-backup/Conflicts_ar_light.png) |

### 05-settings-categories-and-tags · Settings, Categories and Tags

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **Settings**: Settings, from the gear on Home | [png](dark-en/05-settings-categories-and-tags/Settings.png) | [png](light-en/05-settings-categories-and-tags/Settings_light.png) | [png](dark-ar/05-settings-categories-and-tags/Settings_ar.png) | [png](light-ar/05-settings-categories-and-tags/Settings_ar_light.png) |
| **Categories**: Categories list (manage) | [png](dark-en/05-settings-categories-and-tags/Categories.png) | [png](light-en/05-settings-categories-and-tags/Categories_light.png) | [png](dark-ar/05-settings-categories-and-tags/Categories_ar.png) | [png](light-ar/05-settings-categories-and-tags/Categories_ar_light.png) |
| **EditCategory**: Add or edit a Category: name, colour, icon | [png](dark-en/05-settings-categories-and-tags/EditCategory.png) | [png](light-en/05-settings-categories-and-tags/EditCategory_light.png) | [png](dark-ar/05-settings-categories-and-tags/EditCategory_ar.png) | [png](light-ar/05-settings-categories-and-tags/EditCategory_ar_light.png) |
| **DeleteCategory**: Delete a Category: move its Entries | [png](dark-en/05-settings-categories-and-tags/DeleteCategory.png) | [png](light-en/05-settings-categories-and-tags/DeleteCategory_light.png) | [png](dark-ar/05-settings-categories-and-tags/DeleteCategory_ar.png) | [png](light-ar/05-settings-categories-and-tags/DeleteCategory_ar_light.png) |
| **Tags**: Tags list (manage), with a duplicate to merge | [png](dark-en/05-settings-categories-and-tags/Tags.png) | [png](light-en/05-settings-categories-and-tags/Tags_light.png) | [png](dark-ar/05-settings-categories-and-tags/Tags_ar.png) | [png](light-ar/05-settings-categories-and-tags/Tags_ar_light.png) |
| **EditTag**: Add or edit a Tag: name, colour | [png](dark-en/05-settings-categories-and-tags/EditTag.png) | [png](light-en/05-settings-categories-and-tags/EditTag_light.png) | [png](dark-ar/05-settings-categories-and-tags/EditTag_ar.png) | [png](light-ar/05-settings-categories-and-tags/EditTag_ar_light.png) |

### 06-accounts · Accounts

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **AccountType**: Add Account: pick a kind | [png](dark-en/06-accounts/AccountType.png) | [png](light-en/06-accounts/AccountType_light.png) | [png](dark-ar/06-accounts/AccountType_ar.png) | [png](light-ar/06-accounts/AccountType_ar_light.png) |
| **NewBankAccount**: New Bank Account: preview, debit cards inside | [png](dark-en/06-accounts/NewBankAccount.png) | [png](light-en/06-accounts/NewBankAccount_light.png) | [png](dark-ar/06-accounts/NewBankAccount_ar.png) | [png](light-ar/06-accounts/NewBankAccount_ar_light.png) |
| **NewCreditCard**: New Credit Card: live card preview | [png](dark-en/06-accounts/NewCreditCard.png) | [png](light-en/06-accounts/NewCreditCard_light.png) | [png](dark-ar/06-accounts/NewCreditCard_ar.png) | [png](light-ar/06-accounts/NewCreditCard_ar_light.png) |
| **DeleteAccount**: Delete an Account: the blocked dialog | [png](dark-en/06-accounts/DeleteAccount.png) | [png](light-en/06-accounts/DeleteAccount_light.png) | [png](dark-ar/06-accounts/DeleteAccount_ar.png) | [png](light-ar/06-accounts/DeleteAccount_ar_light.png) |

### 07-tags-on-add-expense · Tags on Add Expense

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **ExpenseTags**: Tags on Add Expense: chips, suggestions | [png](dark-en/07-tags-on-add-expense/ExpenseTags.png) | [png](light-en/07-tags-on-add-expense/ExpenseTags_light.png) | [png](dark-ar/07-tags-on-add-expense/ExpenseTags_ar.png) | [png](light-ar/07-tags-on-add-expense/ExpenseTags_ar_light.png) |
| **TagSheet**: Tag picker sheet: search, create with a colour | [png](dark-en/07-tags-on-add-expense/TagSheet.png) | [png](light-en/07-tags-on-add-expense/TagSheet_light.png) | [png](dark-ar/07-tags-on-add-expense/TagSheet_ar.png) | [png](light-ar/07-tags-on-add-expense/TagSheet_ar_light.png) |

### 08-components · Components

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **CompFoundations**: Components: foundations | [png](dark-en/08-components/CompFoundations.png) | [png](light-en/08-components/CompFoundations_light.png) | [png](dark-ar/08-components/CompFoundations_ar.png) | [png](light-ar/08-components/CompFoundations_ar_light.png) |
| **CompMoney**: Components: money and text | [png](dark-en/08-components/CompMoney.png) | [png](light-en/08-components/CompMoney_light.png) | [png](dark-ar/08-components/CompMoney_ar.png) | [png](light-ar/08-components/CompMoney_ar_light.png) |
| **CompControls**: Components: buttons and controls | [png](dark-en/08-components/CompControls.png) | [png](light-en/08-components/CompControls_light.png) | [png](dark-ar/08-components/CompControls_ar.png) | [png](light-ar/08-components/CompControls_ar_light.png) |
| **CompFields**: Components: fields and pickers | [png](dark-en/08-components/CompFields.png) | [png](light-en/08-components/CompFields_light.png) | [png](dark-ar/08-components/CompFields_ar.png) | [png](light-ar/08-components/CompFields_ar_light.png) |
| **CompRows**: Components: rows and cards | [png](dark-en/08-components/CompRows.png) | [png](light-en/08-components/CompRows_light.png) | [png](dark-ar/08-components/CompRows_ar.png) | [png](light-ar/08-components/CompRows_ar_light.png) |
| **CompBars**: Components: bars, sheets and charts | [png](dark-en/08-components/CompBars.png) | [png](light-en/08-components/CompBars_light.png) | [png](dark-ar/08-components/CompBars_ar.png) | [png](light-ar/08-components/CompBars_ar_light.png) |

### 09-components-motion-delete-and-dialogs-she · Components: motion, delete and dialogs, sheets

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **CompMotion**: Components: motion (live, loops) | [png](dark-en/09-components-motion-delete-and-dialogs-she/CompMotion.png) | [png](light-en/09-components-motion-delete-and-dialogs-she/CompMotion_light.png) | [png](dark-ar/09-components-motion-delete-and-dialogs-she/CompMotion_ar.png) | [png](light-ar/09-components-motion-delete-and-dialogs-she/CompMotion_ar_light.png) |
| **CompDialogs**: Components: delete buttons and dialogs | [png](dark-en/09-components-motion-delete-and-dialogs-she/CompDialogs.png) | [png](light-en/09-components-motion-delete-and-dialogs-she/CompDialogs_light.png) | [png](dark-ar/09-components-motion-delete-and-dialogs-she/CompDialogs_ar.png) | [png](light-ar/09-components-motion-delete-and-dialogs-she/CompDialogs_ar_light.png) |
| **CompSheets**: Components: bottom sheets | [png](dark-en/09-components-motion-delete-and-dialogs-she/CompSheets.png) | [png](light-en/09-components-motion-delete-and-dialogs-she/CompSheets_light.png) | [png](dark-ar/09-components-motion-delete-and-dialogs-she/CompSheets_ar.png) | [png](light-ar/09-components-motion-delete-and-dialogs-she/CompSheets_ar_light.png) |

### 10-budgets-15 · Budgets (#15)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **BudgetSet**: Set a Monthly Budget and limits (#15) · one over | [png](dark-en/10-budgets-15/BudgetSet.png) | [png](light-en/10-budgets-15/BudgetSet_light.png) | [png](dark-ar/10-budgets-15/BudgetSet_ar.png) | [png](light-ar/10-budgets-15/BudgetSet_ar_light.png) |
| **BudgetEmpty**: Budgets (#15) · none set yet | [png](dark-en/10-budgets-15/BudgetEmpty.png) | [png](light-en/10-budgets-15/BudgetEmpty_light.png) | [png](dark-ar/10-budgets-15/BudgetEmpty_ar.png) | [png](light-ar/10-budgets-15/BudgetEmpty_ar_light.png) |
| **LimitEdit**: Edit a limit (#15) · sheet | [png](dark-en/10-budgets-15/LimitEdit.png) | [png](light-en/10-budgets-15/LimitEdit_light.png) | [png](dark-ar/10-budgets-15/LimitEdit_ar.png) | [png](light-ar/10-budgets-15/LimitEdit_ar_light.png) |

### 11-new-installment-plan-11 · New Installment Plan (#11)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **InstallmentNew**: New Installment Plan (#11) · live preview | [png](dark-en/11-new-installment-plan-11/InstallmentNew.png) | [png](light-en/11-new-installment-plan-11/InstallmentNew_light.png) | [png](dark-ar/11-new-installment-plan-11/InstallmentNew_ar.png) | [png](light-ar/11-new-installment-plan-11/InstallmentNew_ar_light.png) |
| **InstallmentZero**: New Installment Plan (#11) · 0% looks normal | [png](dark-en/11-new-installment-plan-11/InstallmentZero.png) | [png](light-en/11-new-installment-plan-11/InstallmentZero_light.png) | [png](dark-ar/11-new-installment-plan-11/InstallmentZero_ar.png) | [png](light-ar/11-new-installment-plan-11/InstallmentZero_ar_light.png) |
| **InstallmentBad**: New Installment Plan (#11) · incomplete, invalid rate | [png](dark-en/11-new-installment-plan-11/InstallmentBad.png) | [png](light-en/11-new-installment-plan-11/InstallmentBad_light.png) | [png](dark-ar/11-new-installment-plan-11/InstallmentBad_ar.png) | [png](light-ar/11-new-installment-plan-11/InstallmentBad_ar_light.png) |

### 12-passphrase-18-and-pin-17 · Passphrase (#18) and PIN (#17)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **PassphraseSet**: First export: set a Passphrase (#18) | [png](dark-en/12-passphrase-18-and-pin-17/PassphraseSet.png) | [png](light-en/12-passphrase-18-and-pin-17/PassphraseSet_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PassphraseSet_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PassphraseSet_ar_light.png) |
| **PassphraseChange**: Change Passphrase (#18) · repeat not matching | [png](dark-en/12-passphrase-18-and-pin-17/PassphraseChange.png) | [png](light-en/12-passphrase-18-and-pin-17/PassphraseChange_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PassphraseChange_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PassphraseChange_ar_light.png) |
| **PassphraseWrong**: Import: wrong Passphrase (#18) | [png](dark-en/12-passphrase-18-and-pin-17/PassphraseWrong.png) | [png](light-en/12-passphrase-18-and-pin-17/PassphraseWrong_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PassphraseWrong_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PassphraseWrong_ar_light.png) |
| **PinSet**: Set a PIN (#17) · enter | [png](dark-en/12-passphrase-18-and-pin-17/PinSet.png) | [png](light-en/12-passphrase-18-and-pin-17/PinSet_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PinSet_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PinSet_ar_light.png) |
| **PinMismatch**: Set a PIN (#17) · repeat doesn't match | [png](dark-en/12-passphrase-18-and-pin-17/PinMismatch.png) | [png](light-en/12-passphrase-18-and-pin-17/PinMismatch_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PinMismatch_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PinMismatch_ar_light.png) |
| **PinChange**: Change PIN (#17) · current, new, repeat | [png](dark-en/12-passphrase-18-and-pin-17/PinChange.png) | [png](light-en/12-passphrase-18-and-pin-17/PinChange_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PinChange_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PinChange_ar_light.png) |
| **PinFingerprint**: After the PIN: turn fingerprint on (#17) | [png](dark-en/12-passphrase-18-and-pin-17/PinFingerprint.png) | [png](light-en/12-passphrase-18-and-pin-17/PinFingerprint_light.png) | [png](dark-ar/12-passphrase-18-and-pin-17/PinFingerprint_ar.png) | [png](light-ar/12-passphrase-18-and-pin-17/PinFingerprint_ar_light.png) |

### 13-debit-card-chips-and-currency-rates-63-6 · Debit Card chips and currency rates (#63, #64)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **DebitChips**: Debit Card chips on Add Expense (#63) | [png](dark-en/13-debit-card-chips-and-currency-rates-63-6/DebitChips.png) | [png](light-en/13-debit-card-chips-and-currency-rates-63-6/DebitChips_light.png) | [png](dark-ar/13-debit-card-chips-and-currency-rates-63-6/DebitChips_ar.png) | [png](light-ar/13-debit-card-chips-and-currency-rates-63-6/DebitChips_ar_light.png) |
| **CurrencyRates**: Currency sheet rows with rates (#64) | [png](dark-en/13-debit-card-chips-and-currency-rates-63-6/CurrencyRates.png) | [png](light-en/13-debit-card-chips-and-currency-rates-63-6/CurrencyRates_light.png) | [png](dark-ar/13-debit-card-chips-and-currency-rates-63-6/CurrencyRates_ar.png) | [png](light-ar/13-debit-card-chips-and-currency-rates-63-6/CurrencyRates_ar_light.png) |

### 14-on-device-models-69-70 · On-device models (#69, #70)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **Models**: Settings → on-device models (#69, #70) | [png](dark-en/14-on-device-models-69-70/Models.png) | [png](light-en/14-on-device-models-69-70/Models_light.png) | [png](dark-ar/14-on-device-models-69-70/Models_ar.png) | [png](light-ar/14-on-device-models-69-70/Models_ar_light.png) |
| **ModelStates**: Model download states (#69) | [png](dark-en/14-on-device-models-69-70/ModelStates.png) | [png](light-en/14-on-device-models-69-70/ModelStates_light.png) | [png](dark-ar/14-on-device-models-69-70/ModelStates_ar.png) | [png](light-ar/14-on-device-models-69-70/ModelStates_ar_light.png) |
| **SetupCard**: No Reading Model: the Set up card replaces quick entry (#69) | [png](dark-en/14-on-device-models-69-70/SetupCard.png) | [png](light-en/14-on-device-models-69-70/SetupCard_light.png) | [png](dark-ar/14-on-device-models-69-70/SetupCard_ar.png) | [png](light-ar/14-on-device-models-69-70/SetupCard_ar_light.png) |
| **OnboardingModel**: Onboarding 4: offer the model, skippable (#69) | [png](dark-en/14-on-device-models-69-70/OnboardingModel.png) | [png](light-en/14-on-device-models-69-70/OnboardingModel_light.png) | [png](dark-ar/14-on-device-models-69-70/OnboardingModel_ar.png) | [png](light-ar/14-on-device-models-69-70/OnboardingModel_ar_light.png) |
| **SharedNoModel**: Shared text or link with no model (#69) | [png](dark-en/14-on-device-models-69-70/SharedNoModel.png) | [png](light-en/14-on-device-models-69-70/SharedNoModel_light.png) | [png](dark-ar/14-on-device-models-69-70/SharedNoModel_ar.png) | [png](light-ar/14-on-device-models-69-70/SharedNoModel_ar_light.png) |

### 15-reading-a-receipt-71 · Reading a receipt (#71)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **ScanSheet**: Scan: camera or gallery (#71) | [png](dark-en/15-reading-a-receipt-71/ScanSheet.png) | [png](light-en/15-reading-a-receipt-71/ScanSheet_light.png) | [png](dark-ar/15-reading-a-receipt-71/ScanSheet_ar.png) | [png](light-ar/15-reading-a-receipt-71/ScanSheet_ar_light.png) |
| **ReceiptReading**: Reading… (#71) | [png](dark-en/15-reading-a-receipt-71/ReceiptReading.png) | [png](light-en/15-reading-a-receipt-71/ReceiptReading_light.png) | [png](dark-ar/15-reading-a-receipt-71/ReceiptReading_ar.png) | [png](light-ar/15-reading-a-receipt-71/ReceiptReading_ar_light.png) |
| **ReceiptConfirm**: Receipt read: confirm the draft (#71) | [png](dark-en/15-reading-a-receipt-71/ReceiptConfirm.png) | [png](light-en/15-reading-a-receipt-71/ReceiptConfirm_light.png) | [png](dark-ar/15-reading-a-receipt-71/ReceiptConfirm_ar.png) | [png](light-ar/15-reading-a-receipt-71/ReceiptConfirm_ar_light.png) |
| **ReceiptPartial**: Receipt partly read (#71) | [png](dark-en/15-reading-a-receipt-71/ReceiptPartial.png) | [png](light-en/15-reading-a-receipt-71/ReceiptPartial_light.png) | [png](dark-ar/15-reading-a-receipt-71/ReceiptPartial_ar.png) | [png](light-ar/15-reading-a-receipt-71/ReceiptPartial_ar_light.png) |
| **ReceiptNothing**: Nothing read (#71) | [png](dark-en/15-reading-a-receipt-71/ReceiptNothing.png) | [png](light-en/15-reading-a-receipt-71/ReceiptNothing_light.png) | [png](dark-ar/15-reading-a-receipt-71/ReceiptNothing_ar.png) | [png](light-ar/15-reading-a-receipt-71/ReceiptNothing_ar_light.png) |

### 16-bank-messages-78-81 · Bank Messages (#78–#81)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **BankMessages**: Settings → Bank Messages, Android (#78, #79) | [png](dark-en/16-bank-messages-78-81/BankMessages.png) | [png](light-en/16-bank-messages-78-81/BankMessages_light.png) | [png](dark-ar/16-bank-messages-78-81/BankMessages_ar.png) | [png](light-ar/16-bank-messages-78-81/BankMessages_ar_light.png) |
| **WatchedSenders**: Watched Senders picker (#80) | [png](dark-en/16-bank-messages-78-81/WatchedSenders.png) | [png](light-en/16-bank-messages-78-81/WatchedSenders_light.png) | [png](dark-ar/16-bank-messages-78-81/WatchedSenders_ar.png) | [png](light-ar/16-bank-messages-78-81/WatchedSenders_ar_light.png) |
| **IosBankSetup**: iOS guided Shortcuts setup (#81) | [png](dark-en/16-bank-messages-78-81/IosBankSetup.png) | [png](light-en/16-bank-messages-78-81/IosBankSetup_light.png) | [png](dark-ar/16-bank-messages-78-81/IosBankSetup_ar.png) | [png](light-ar/16-bank-messages-78-81/IosBankSetup_ar_light.png) |
| **InboxDuplicate**: Inbox: Possible Duplicate with Drop (#79) | [png](dark-en/16-bank-messages-78-81/InboxDuplicate.png) | [png](light-en/16-bank-messages-78-81/InboxDuplicate_light.png) | [png](dark-ar/16-bank-messages-78-81/InboxDuplicate_ar.png) | [png](light-ar/16-bank-messages-78-81/InboxDuplicate_ar_light.png) |

### 17-bill-split-83-85 · Bill Split (#83–#85)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **SplitDraft**: Bill Split draft: continue or start over (#83) | [png](dark-en/17-bill-split-83-85/SplitDraft.png) | [png](light-en/17-bill-split-83-85/SplitDraft_light.png) | [png](dark-ar/17-bill-split-83-85/SplitDraft_ar.png) | [png](light-ar/17-bill-split-83-85/SplitDraft_ar_light.png) |
| **SplitPeople**: Bill Split 1: people (#83) | [png](dark-en/17-bill-split-83-85/SplitPeople.png) | [png](light-en/17-bill-split-83-85/SplitPeople_light.png) | [png](dark-ar/17-bill-split-83-85/SplitPeople_ar.png) | [png](light-ar/17-bill-split-83-85/SplitPeople_ar_light.png) |
| **SplitDishes**: Bill Split 2: dishes and who ate them (#84) | [png](dark-en/17-bill-split-83-85/SplitDishes.png) | [png](light-en/17-bill-split-83-85/SplitDishes_light.png) | [png](dark-ar/17-bill-split-83-85/SplitDishes_ar.png) | [png](light-ar/17-bill-split-83-85/SplitDishes_ar_light.png) |
| **SplitPartial**: Partial Split sheet per dish (#84) | [png](dark-en/17-bill-split-83-85/SplitPartial.png) | [png](light-en/17-bill-split-83-85/SplitPartial_light.png) | [png](dark-ar/17-bill-split-83-85/SplitPartial_ar.png) | [png](light-ar/17-bill-split-83-85/SplitPartial_ar_light.png) |
| **SplitExtras**: Bill Split 3: Tax and Service, extras, deposit (#84) | [png](dark-en/17-bill-split-83-85/SplitExtras.png) | [png](light-en/17-bill-split-83-85/SplitExtras_light.png) | [png](dark-ar/17-bill-split-83-85/SplitExtras_ar.png) | [png](light-ar/17-bill-split-83-85/SplitExtras_ar_light.png) |
| **SplitWhoPaid**: Bill Split 4: who paid · you paid (#85) | [png](dark-en/17-bill-split-83-85/SplitWhoPaid.png) | [png](light-en/17-bill-split-83-85/SplitWhoPaid_light.png) | [png](dark-ar/17-bill-split-83-85/SplitWhoPaid_ar.png) | [png](light-ar/17-bill-split-83-85/SplitWhoPaid_ar_light.png) |
| **SplitWhoPaidCases**: Bill Split 4: someone else paid, not in the bill (#85) | [png](dark-en/17-bill-split-83-85/SplitWhoPaidCases.png) | [png](light-en/17-bill-split-83-85/SplitWhoPaidCases_light.png) | [png](dark-ar/17-bill-split-83-85/SplitWhoPaidCases_ar.png) | [png](light-ar/17-bill-split-83-85/SplitWhoPaidCases_ar_light.png) |
| **SplitResult**: Bill Split 5: each share, share as text (#85) | [png](dark-en/17-bill-split-83-85/SplitResult.png) | [png](light-en/17-bill-split-83-85/SplitResult_light.png) | [png](dark-ar/17-bill-split-83-85/SplitResult_ar.png) | [png](light-ar/17-bill-split-83-85/SplitResult_ar_light.png) |
| **InboxPaybacks**: Paybacks waiting in the Inbox (#85) | [png](dark-en/17-bill-split-83-85/InboxPaybacks.png) | [png](light-en/17-bill-split-83-85/InboxPaybacks_light.png) | [png](dark-ar/17-bill-split-83-85/InboxPaybacks_ar.png) | [png](light-ar/17-bill-split-83-85/InboxPaybacks_ar_light.png) |
| **PeopleView**: People and their unpaid Paybacks (#85) | [png](dark-en/17-bill-split-83-85/PeopleView.png) | [png](light-en/17-bill-split-83-85/PeopleView_light.png) | [png](dark-ar/17-bill-split-83-85/PeopleView_ar.png) | [png](light-ar/17-bill-split-83-85/PeopleView_ar_light.png) |

### 18-theme-additions-dec-19 · Theme additions (Dec 19)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **ThemeAdditions**: Theme additions for the Dec 19 screens | [png](dark-en/18-theme-additions-dec-19/ThemeAdditions.png) | [png](light-en/18-theme-additions-dec-19/ThemeAdditions_light.png) | [png](dark-ar/18-theme-additions-dec-19/ThemeAdditions_ar.png) | [png](light-ar/18-theme-additions-dec-19/ThemeAdditions_ar_light.png) |

### 19-ways-in-to-the-new-features · Ways in to the new features

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **NavMap**: Navigation map: every new feature's way in | [png](dark-en/19-ways-in-to-the-new-features/NavMap.png) | [png](light-en/19-ways-in-to-the-new-features/NavMap_light.png) | [png](dark-ar/19-ways-in-to-the-new-features/NavMap_ar.png) | [png](light-ar/19-ways-in-to-the-new-features/NavMap_ar_light.png) |
| **HomeEntry**: Home: ways in to Budgets, Paybacks, Scan and the add menu | [png](dark-en/19-ways-in-to-the-new-features/HomeEntry.png) | [png](light-en/19-ways-in-to-the-new-features/HomeEntry_light.png) | [png](dark-ar/19-ways-in-to-the-new-features/HomeEntry_ar.png) | [png](light-ar/19-ways-in-to-the-new-features/HomeEntry_ar_light.png) |
| **AddMenu**: The + add menu: Expense, Scan, Split, Installment, Trip | [png](dark-en/19-ways-in-to-the-new-features/AddMenu.png) | [png](light-en/19-ways-in-to-the-new-features/AddMenu_light.png) | [png](dark-ar/19-ways-in-to-the-new-features/AddMenu_ar.png) | [png](light-ar/19-ways-in-to-the-new-features/AddMenu_ar_light.png) |
| **SettingsV2**: Settings v2: where the new features live | [png](dark-en/19-ways-in-to-the-new-features/SettingsV2.png) | [png](light-en/19-ways-in-to-the-new-features/SettingsV2_light.png) | [png](dark-ar/19-ways-in-to-the-new-features/SettingsV2_ar.png) | [png](light-ar/19-ways-in-to-the-new-features/SettingsV2_ar_light.png) |
| **AccountsPlans**: Accounts: Installment Plans under their card and in their own section | [png](dark-en/19-ways-in-to-the-new-features/AccountsPlans.png) | [png](light-en/19-ways-in-to-the-new-features/AccountsPlans_light.png) | [png](dark-ar/19-ways-in-to-the-new-features/AccountsPlans_ar.png) | [png](light-ar/19-ways-in-to-the-new-features/AccountsPlans_ar_light.png) |

### 20-account-picker-sheet-89 · Account picker sheet (#89)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **AccountField**: AccountField and AccountSheet rows (#89) | [png](dark-en/20-account-picker-sheet-89/AccountField.png) | [png](light-en/20-account-picker-sheet-89/AccountField_light.png) | [png](dark-ar/20-account-picker-sheet-89/AccountField_ar.png) | [png](light-ar/20-account-picker-sheet-89/AccountField_ar_light.png) |
| **AccountSheet**: AccountSheet: pick an Account, grouped by type (#89) | [png](dark-en/20-account-picker-sheet-89/AccountSheet.png) | [png](light-en/20-account-picker-sheet-89/AccountSheet_light.png) | [png](dark-ar/20-account-picker-sheet-89/AccountSheet_ar.png) | [png](light-ar/20-account-picker-sheet-89/AccountSheet_ar_light.png) |
| **AccountSheetExternal**: AccountSheet with External first, for a Transfer or Exchange side (#89) | [png](dark-en/20-account-picker-sheet-89/AccountSheetExternal.png) | [png](light-en/20-account-picker-sheet-89/AccountSheetExternal_light.png) | [png](dark-ar/20-account-picker-sheet-89/AccountSheetExternal_ar.png) | [png](light-ar/20-account-picker-sheet-89/AccountSheetExternal_ar_light.png) |
| **AddExpenseAccount**: Add Expense: Account field, Debit Card chips unchanged (#89) | [png](dark-en/20-account-picker-sheet-89/AddExpenseAccount.png) | [png](light-en/20-account-picker-sheet-89/AddExpenseAccount_light.png) | [png](dark-ar/20-account-picker-sheet-89/AddExpenseAccount_ar.png) | [png](light-ar/20-account-picker-sheet-89/AddExpenseAccount_ar_light.png) |
| **TransferAccount**: Transfer: From and To Account fields (#89) | [png](dark-en/20-account-picker-sheet-89/TransferAccount.png) | [png](light-en/20-account-picker-sheet-89/TransferAccount_light.png) | [png](dark-ar/20-account-picker-sheet-89/TransferAccount_ar.png) | [png](light-ar/20-account-picker-sheet-89/TransferAccount_ar_light.png) |
| **TransferExternal**: Transfer from External (#89) | [png](dark-en/20-account-picker-sheet-89/TransferExternal.png) | [png](light-en/20-account-picker-sheet-89/TransferExternal_light.png) | [png](dark-ar/20-account-picker-sheet-89/TransferExternal_ar.png) | [png](light-ar/20-account-picker-sheet-89/TransferExternal_ar_light.png) |
| **ExchangeAccount**: Exchange: From and To Account fields (#89) | [png](dark-en/20-account-picker-sheet-89/ExchangeAccount.png) | [png](light-en/20-account-picker-sheet-89/ExchangeAccount_light.png) | [png](dark-ar/20-account-picker-sheet-89/ExchangeAccount_ar.png) | [png](light-ar/20-account-picker-sheet-89/ExchangeAccount_ar_light.png) |
| **ExchangeExternal**: Exchange from External, e.g. a money changer (#89) | [png](dark-en/20-account-picker-sheet-89/ExchangeExternal.png) | [png](light-en/20-account-picker-sheet-89/ExchangeExternal_light.png) | [png](dark-ar/20-account-picker-sheet-89/ExchangeExternal_ar.png) | [png](light-ar/20-account-picker-sheet-89/ExchangeExternal_ar_light.png) |
| **RecurringAccount**: Recurring Rule form: Account field (#89) | [png](dark-en/20-account-picker-sheet-89/RecurringAccount.png) | [png](light-en/20-account-picker-sheet-89/RecurringAccount_light.png) | [png](dark-ar/20-account-picker-sheet-89/RecurringAccount_ar.png) | [png](light-ar/20-account-picker-sheet-89/RecurringAccount_ar_light.png) |

### 21-cash-wallets-90 · Cash Wallets (#90)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **AccountTypeWallet**: Add Account: the Cash Wallet card opens the wallet sheet (#90) | [png](dark-en/21-cash-wallets-90/AccountTypeWallet.png) | [png](light-en/21-cash-wallets-90/AccountTypeWallet_light.png) | [png](dark-ar/21-cash-wallets-90/AccountTypeWallet_ar.png) | [png](light-ar/21-cash-wallets-90/AccountTypeWallet_ar_light.png) |
| **NewCashWallet**: New Cash Wallet sheet: a second EGP wallet (#90) | [png](dark-en/21-cash-wallets-90/NewCashWallet.png) | [png](light-en/21-cash-wallets-90/NewCashWallet_light.png) | [png](dark-ar/21-cash-wallets-90/NewCashWallet_ar.png) | [png](light-ar/21-cash-wallets-90/NewCashWallet_ar_light.png) |
| **NewCashWalletTitle**: New Cash Wallet: second EGP wallet needs a title, Add disabled (#90) | [png](dark-en/21-cash-wallets-90/NewCashWalletTitle.png) | [png](light-en/21-cash-wallets-90/NewCashWalletTitle_light.png) | [png](dark-ar/21-cash-wallets-90/NewCashWalletTitle_ar.png) | [png](light-ar/21-cash-wallets-90/NewCashWalletTitle_ar_light.png) |
| **NewCashWalletFirst**: New Cash Wallet: first EGP wallet, default on and locked (#90) | [png](dark-en/21-cash-wallets-90/NewCashWalletFirst.png) | [png](light-en/21-cash-wallets-90/NewCashWalletFirst_light.png) | [png](dark-ar/21-cash-wallets-90/NewCashWalletFirst_ar.png) | [png](light-ar/21-cash-wallets-90/NewCashWalletFirst_ar_light.png) |
| **EditCashWallet**: Edit Cash Wallet: currency fixed, Delete at the end (#90) | [png](dark-en/21-cash-wallets-90/EditCashWallet.png) | [png](light-en/21-cash-wallets-90/EditCashWallet_light.png) | [png](dark-ar/21-cash-wallets-90/EditCashWallet_ar.png) | [png](light-ar/21-cash-wallets-90/EditCashWallet_ar_light.png) |
| **AccountsWallets**: Accounts: two EGP Cash Wallets, Default tag (#90) | [png](dark-en/21-cash-wallets-90/AccountsWallets.png) | [png](light-en/21-cash-wallets-90/AccountsWallets_light.png) | [png](dark-ar/21-cash-wallets-90/AccountsWallets_ar.png) | [png](light-ar/21-cash-wallets-90/AccountsWallets_ar_light.png) |
| **DeleteCashWallet**: Delete a Cash Wallet with money: move it first (#90) | [png](dark-en/21-cash-wallets-90/DeleteCashWallet.png) | [png](light-en/21-cash-wallets-90/DeleteCashWallet_light.png) | [png](dark-ar/21-cash-wallets-90/DeleteCashWallet_ar.png) | [png](light-ar/21-cash-wallets-90/DeleteCashWallet_ar_light.png) |
| **DeleteCashWalletRate**: Delete: moving to another currency, Day's Rate and fee (#90) | [png](dark-en/21-cash-wallets-90/DeleteCashWalletRate.png) | [png](light-en/21-cash-wallets-90/DeleteCashWalletRate_light.png) | [png](dark-ar/21-cash-wallets-90/DeleteCashWalletRate_ar.png) | [png](light-ar/21-cash-wallets-90/DeleteCashWalletRate_ar_light.png) |
| **DeleteCashWalletEmpty**: Delete an empty Cash Wallet: ConfirmSheet (#90) | [png](dark-en/21-cash-wallets-90/DeleteCashWalletEmpty.png) | [png](light-en/21-cash-wallets-90/DeleteCashWalletEmpty_light.png) | [png](dark-ar/21-cash-wallets-90/DeleteCashWalletEmpty_ar.png) | [png](light-ar/21-cash-wallets-90/DeleteCashWalletEmpty_ar_light.png) |
| **DeleteCashWalletBlocked**: Delete: no Account to move the money to, Delete disabled (#90) | [png](dark-en/21-cash-wallets-90/DeleteCashWalletBlocked.png) | [png](light-en/21-cash-wallets-90/DeleteCashWalletBlocked_light.png) | [png](dark-ar/21-cash-wallets-90/DeleteCashWalletBlocked_ar.png) | [png](light-ar/21-cash-wallets-90/DeleteCashWalletBlocked_ar_light.png) |

### 22-theme-additions-dec-20 · Theme additions (Dec 20)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **ThemeAdditionsDec20**: Theme additions (Dec 20): #89 and #90 | [png](dark-en/22-theme-additions-dec-20/ThemeAdditionsDec20.png) | [png](light-en/22-theme-additions-dec-20/ThemeAdditionsDec20_light.png) | [png](dark-ar/22-theme-additions-dec-20/ThemeAdditionsDec20_ar.png) | [png](light-ar/22-theme-additions-dec-20/ThemeAdditionsDec20_ar_light.png) |

### 23-saving-goals-date-goals-72 · Saving Goals: Date Goals (#72)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **GoalStates**: GoalCard: every state (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalStates.png) | [png](light-en/23-saving-goals-date-goals-72/GoalStates_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalStates_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalStates_ar_light.png) |
| **GoalsEmpty**: Goals: nothing yet (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalsEmpty.png) | [png](light-en/23-saving-goals-date-goals-72/GoalsEmpty_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalsEmpty_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalsEmpty_ar_light.png) |
| **GoalsList**: Goals: behind first, then on track, then Past Goals (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalsList.png) | [png](light-en/23-saving-goals-date-goals-72/GoalsList_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalsList_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalsList_ar_light.png) |
| **GoalNewDate**: New Goal by a date: the needed amount shows as you type (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalNewDate.png) | [png](light-en/23-saving-goals-date-goals-72/GoalNewDate_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalNewDate_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalNewDate_ar_light.png) |
| **GoalPlanWarning**: On Save: the affordable amount is too low, with two fixes (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalPlanWarning.png) | [png](light-en/23-saving-goals-date-goals-72/GoalPlanWarning_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalPlanWarning_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalPlanWarning_ar_light.png) |
| **GoalDetail**: A Date Goal, on track (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalDetail.png) | [png](light-en/23-saving-goals-date-goals-72/GoalDetail_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalDetail_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalDetail_ar_light.png) |
| **GoalBehind**: A Date Goal, behind: put it in, or one of the two fixes (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalBehind.png) | [png](light-en/23-saving-goals-date-goals-72/GoalBehind_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalBehind_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalBehind_ar_light.png) |
| **GoalLate**: Past the target date: Behind, what's left, a new date (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalLate.png) | [png](light-en/23-saving-goals-date-goals-72/GoalLate_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalLate_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalLate_ar_light.png) |
| **GoalForeign**: Target in USD, money kept in EGP (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalForeign.png) | [png](light-en/23-saving-goals-date-goals-72/GoalForeign_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalForeign_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalForeign_ar_light.png) |
| **GoalEdit**: Edit Goal: currency fixed, Delete at the end (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalEdit.png) | [png](light-en/23-saving-goals-date-goals-72/GoalEdit_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalEdit_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalEdit_ar_light.png) |
| **GoalBlocked**: Delete with money left: the Blocked dialog (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalBlocked.png) | [png](light-en/23-saving-goals-date-goals-72/GoalBlocked_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalBlocked_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalBlocked_ar_light.png) |
| **GoalDelete**: Delete at zero: the Confirm dialog (#72) | [png](dark-en/23-saving-goals-date-goals-72/GoalDelete.png) | [png](light-en/23-saving-goals-date-goals-72/GoalDelete_light.png) | [png](dark-ar/23-saving-goals-date-goals-72/GoalDelete_ar.png) | [png](light-ar/23-saving-goals-date-goals-72/GoalDelete_ar_light.png) |

### 24-goals-on-existing-screens-72 · Goals on existing screens (#72)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **GoalsNav**: Goals: ways in from each screen (#72) | [png](dark-en/24-goals-on-existing-screens-72/GoalsNav.png) | [png](light-en/24-goals-on-existing-screens-72/GoalsNav_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/GoalsNav_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/GoalsNav_ar_light.png) |
| **HomeGoals**: Home: the GOALS section, hidden when there are none (#72) | [png](dark-en/24-goals-on-existing-screens-72/HomeGoals.png) | [png](light-en/24-goals-on-existing-screens-72/HomeGoals_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/HomeGoals_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/HomeGoals_ar_light.png) |
| **AccountsGoals**: Accounts: Goals under their Account; the rest in their own section (#72) | [png](dark-en/24-goals-on-existing-screens-72/AccountsGoals.png) | [png](light-en/24-goals-on-existing-screens-72/AccountsGoals_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/AccountsGoals_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/AccountsGoals_ar_light.png) |
| **AddMenuGoals**: The + menu: New Goal (#72) | [png](dark-en/24-goals-on-existing-screens-72/AddMenuGoals.png) | [png](light-en/24-goals-on-existing-screens-72/AddMenuGoals_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/AddMenuGoals_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/AddMenuGoals_ar_light.png) |
| **AccountSheetGoals**: Account picker: a Goals group, last (#72) | [png](dark-en/24-goals-on-existing-screens-72/AccountSheetGoals.png) | [png](light-en/24-goals-on-existing-screens-72/AccountSheetGoals_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/AccountSheetGoals_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/AccountSheetGoals_ar_light.png) |
| **TransferToGoal**: Put money in: a Transfer, filled in (#72) | [png](dark-en/24-goals-on-existing-screens-72/TransferToGoal.png) | [png](light-en/24-goals-on-existing-screens-72/TransferToGoal_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/TransferToGoal_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/TransferToGoal_ar_light.png) |
| **TransferFromGoal**: Take money out: nothing blocks it (#72) | [png](dark-en/24-goals-on-existing-screens-72/TransferFromGoal.png) | [png](light-en/24-goals-on-existing-screens-72/TransferFromGoal_light.png) | [png](dark-ar/24-goals-on-existing-screens-72/TransferFromGoal_ar.png) | [png](light-ar/24-goals-on-existing-screens-72/TransferFromGoal_ar_light.png) |

### 25-weekly-and-monthly-goals-73 · Weekly and Monthly Goals (#73)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **GoalNewWeekly**: New Weekly Goal; Monthly is the same form (#73) | [png](dark-en/25-weekly-and-monthly-goals-73/GoalNewWeekly.png) | [png](light-en/25-weekly-and-monthly-goals-73/GoalNewWeekly_light.png) | [png](dark-ar/25-weekly-and-monthly-goals-73/GoalNewWeekly_ar.png) | [png](light-ar/25-weekly-and-monthly-goals-73/GoalNewWeekly_ar_light.png) |
| **GoalWeekly**: A Weekly Goal: this week, a missed week, no carry-over (#73) | [png](dark-en/25-weekly-and-monthly-goals-73/GoalWeekly.png) | [png](light-en/25-weekly-and-monthly-goals-73/GoalWeekly_light.png) | [png](dark-ar/25-weekly-and-monthly-goals-73/GoalWeekly_ar.png) | [png](light-ar/25-weekly-and-monthly-goals-73/GoalWeekly_ar_light.png) |
| **GoalMonthly**: A Monthly Goal, on track (#73) | [png](dark-en/25-weekly-and-monthly-goals-73/GoalMonthly.png) | [png](light-en/25-weekly-and-monthly-goals-73/GoalMonthly_light.png) | [png](dark-ar/25-weekly-and-monthly-goals-73/GoalMonthly_ar.png) | [png](light-ar/25-weekly-and-monthly-goals-73/GoalMonthly_ar_light.png) |
| **GoalStop**: Stopping a Weekly or Monthly Goal offers Use (#73, #74) | [png](dark-en/25-weekly-and-monthly-goals-73/GoalStop.png) | [png](light-en/25-weekly-and-monthly-goals-73/GoalStop_light.png) | [png](dark-ar/25-weekly-and-monthly-goals-73/GoalStop_ar.png) | [png](light-ar/25-weekly-and-monthly-goals-73/GoalStop_ar_light.png) |

### 26-reached-use-past-goals-and-the-trip-link · Reached, Use, Past Goals and the Trip link (#74)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **GoalReached**: Reached: Use or Keep saving (#74) | [png](dark-en/26-reached-use-past-goals-and-the-trip-link/GoalReached.png) | [png](light-en/26-reached-use-past-goals-and-the-trip-link/GoalReached_light.png) | [png](dark-ar/26-reached-use-past-goals-and-the-trip-link/GoalReached_ar.png) | [png](light-ar/26-reached-use-past-goals-and-the-trip-link/GoalReached_ar_light.png) |
| **GoalUse**: Use: the parent Account is picked already (#74) | [png](dark-en/26-reached-use-past-goals-and-the-trip-link/GoalUse.png) | [png](light-en/26-reached-use-past-goals-and-the-trip-link/GoalUse_light.png) | [png](dark-ar/26-reached-use-past-goals-and-the-trip-link/GoalUse_ar.png) | [png](light-ar/26-reached-use-past-goals-and-the-trip-link/GoalUse_ar_light.png) |
| **GoalKeepSaving**: Keep saving: a higher target and a new date (#74) | [png](dark-en/26-reached-use-past-goals-and-the-trip-link/GoalKeepSaving.png) | [png](light-en/26-reached-use-past-goals-and-the-trip-link/GoalKeepSaving_light.png) | [png](dark-ar/26-reached-use-past-goals-and-the-trip-link/GoalKeepSaving_ar.png) | [png](light-ar/26-reached-use-past-goals-and-the-trip-link/GoalKeepSaving_ar_light.png) |
| **GoalsPast**: Past Goals (#74) | [png](dark-en/26-reached-use-past-goals-and-the-trip-link/GoalsPast.png) | [png](light-en/26-reached-use-past-goals-and-the-trip-link/GoalsPast_light.png) | [png](dark-ar/26-reached-use-past-goals-and-the-trip-link/GoalsPast_ar.png) | [png](light-ar/26-reached-use-past-goals-and-the-trip-link/GoalsPast_ar_light.png) |
| **NewTripGoal**: New Trip: the linked Goal's amount offered as the Trip Budget (#74) | [png](dark-en/26-reached-use-past-goals-and-the-trip-link/NewTripGoal.png) | [png](light-en/26-reached-use-past-goals-and-the-trip-link/NewTripGoal_light.png) | [png](dark-ar/26-reached-use-past-goals-and-the-trip-link/NewTripGoal_ar.png) | [png](light-ar/26-reached-use-past-goals-and-the-trip-link/NewTripGoal_ar_light.png) |
| **GoalTripStart**: The linked Trip's first day opens Use (#74) | [png](dark-en/26-reached-use-past-goals-and-the-trip-link/GoalTripStart.png) | [png](light-en/26-reached-use-past-goals-and-the-trip-link/GoalTripStart_light.png) | [png](dark-ar/26-reached-use-past-goals-and-the-trip-link/GoalTripStart_ar.png) | [png](light-ar/26-reached-use-past-goals-and-the-trip-link/GoalTripStart_ar_light.png) |

### 27-goal-notifications-75 · Goal notifications (#75)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **GoalNotify**: A period reminder and a progress note on the lock screen (#75) | [png](dark-en/27-goal-notifications-75/GoalNotify.png) | [png](light-en/27-goal-notifications-75/GoalNotify_light.png) | [png](dark-ar/27-goal-notifications-75/GoalNotify_ar.png) | [png](light-ar/27-goal-notifications-75/GoalNotify_ar_light.png) |
| **GoalLines**: Notification lines in both languages, to approve (#75) | [png](dark-en/27-goal-notifications-75/GoalLines.png) | [png](light-en/27-goal-notifications-75/GoalLines_light.png) | [png](dark-ar/27-goal-notifications-75/GoalLines_ar.png) | [png](light-ar/27-goal-notifications-75/GoalLines_ar_light.png) |

### 28-put-into-goals-in-reports-76 · Put into Goals in Reports (#76)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **ReportsGoals**: Reports: Put into Goals, apart from in and out (#76) | [png](dark-en/28-put-into-goals-in-reports-76/ReportsGoals.png) | [png](light-en/28-put-into-goals-in-reports-76/ReportsGoals_light.png) | [png](dark-ar/28-put-into-goals-in-reports-76/ReportsGoals_ar.png) | [png](light-ar/28-put-into-goals-in-reports-76/ReportsGoals_ar_light.png) |

### 29-goal-rules-and-theme-additions-dec-22 · Goal rules and theme additions (Dec 22)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **GoalRules**: Rules behind the Goal numbers (#72, #73) | [png](dark-en/29-goal-rules-and-theme-additions-dec-22/GoalRules.png) | [png](light-en/29-goal-rules-and-theme-additions-dec-22/GoalRules_light.png) | [png](dark-ar/29-goal-rules-and-theme-additions-dec-22/GoalRules_ar.png) | [png](light-ar/29-goal-rules-and-theme-additions-dec-22/GoalRules_ar_light.png) |
| **ThemeAdditionsGoals**: Theme additions for Goals | [png](dark-en/29-goal-rules-and-theme-additions-dec-22/ThemeAdditionsGoals.png) | [png](light-en/29-goal-rules-and-theme-additions-dec-22/ThemeAdditionsGoals_light.png) | [png](dark-ar/29-goal-rules-and-theme-additions-dec-22/ThemeAdditionsGoals_ar.png) | [png](light-ar/29-goal-rules-and-theme-additions-dec-22/ThemeAdditionsGoals_ar_light.png) |

### 30-sync-start-and-scan-166 · Sync: start and scan (#166)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **SyncFlow**: Which phone shows what, step by step (#166) | [png](dark-en/30-sync-start-and-scan-166/SyncFlow.png) | [png](light-en/30-sync-start-and-scan-166/SyncFlow_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SyncFlow_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SyncFlow_ar_light.png) |
| **SecuritySync**: Security and backup: the Sync row (#166) | [png](dark-en/30-sync-start-and-scan-166/SecuritySync.png) | [png](light-en/30-sync-start-and-scan-166/SecuritySync_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SecuritySync_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SecuritySync_ar_light.png) |
| **SyncStart**: Start: show a code, or scan one (#166) | [png](dark-en/30-sync-start-and-scan-166/SyncStart.png) | [png](light-en/30-sync-start-and-scan-166/SyncStart_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SyncStart_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SyncStart_ar_light.png) |
| **SyncCode**: The code, waiting for the other phone (#166) | [png](dark-en/30-sync-start-and-scan-166/SyncCode.png) | [png](light-en/30-sync-start-and-scan-166/SyncCode_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SyncCode_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SyncCode_ar_light.png) |
| **SyncScan**: Scanning, the same in light and dark (#166) | [png](dark-en/30-sync-start-and-scan-166/SyncScan.png) | [png](light-en/30-sync-start-and-scan-166/SyncScan_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SyncScan_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SyncScan_ar_light.png) |
| **SyncScanWrong**: A code that isn't a Sync code; the camera keeps looking (#166) | [png](dark-en/30-sync-start-and-scan-166/SyncScanWrong.png) | [png](light-en/30-sync-start-and-scan-166/SyncScanWrong_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SyncScanWrong_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SyncScanWrong_ar_light.png) |
| **SyncCameraOff**: Camera refused: settings, or show the code here (#166) | [png](dark-en/30-sync-start-and-scan-166/SyncCameraOff.png) | [png](light-en/30-sync-start-and-scan-166/SyncCameraOff_light.png) | [png](dark-ar/30-sync-start-and-scan-166/SyncCameraOff_ar.png) | [png](light-ar/30-sync-start-and-scan-166/SyncCameraOff_ar_light.png) |

### 31-sync-agree-and-result-166 · Sync: agree, sync, done (#166)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **SyncConfirm**: On the phone that scanned, before anything starts (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncConfirm.png) | [png](light-en/31-sync-agree-and-result-166/SyncConfirm_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncConfirm_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncConfirm_ar_light.png) |
| **SyncConfirmOne**: The same, when only this phone is updated (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncConfirmOne.png) | [png](light-en/31-sync-agree-and-result-166/SyncConfirmOne_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncConfirmOne_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncConfirmOne_ar_light.png) |
| **SyncSecret**: First Sync only: the other phone's Passphrase (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncSecret.png) | [png](light-en/31-sync-agree-and-result-166/SyncSecret_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncSecret_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncSecret_ar_light.png) |
| **SyncSecretWrong**: A wrong one: 5 tries in all (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncSecretWrong.png) | [png](light-en/31-sync-agree-and-result-166/SyncSecretWrong_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncSecretWrong_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncSecretWrong_ar_light.png) |
| **SyncSecretCode**: Or its Recovery Code (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncSecretCode.png) | [png](light-en/31-sync-agree-and-result-166/SyncSecretCode_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncSecretCode_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncSecretCode_ar_light.png) |
| **SyncConnected**: Meanwhile, on the other phone (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncConnected.png) | [png](light-en/31-sync-agree-and-result-166/SyncConnected_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncConnected_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncConnected_ar_light.png) |
| **SyncNoPassphrase**: No Passphrase yet, on the phone that showed the code (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncNoPassphrase.png) | [png](light-en/31-sync-agree-and-result-166/SyncNoPassphrase_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncNoPassphrase_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncNoPassphrase_ar_light.png) |
| **SyncNoPassphraseOther**: The same moment, on the phone that scanned (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncNoPassphraseOther.png) | [png](light-en/31-sync-agree-and-result-166/SyncNoPassphraseOther_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncNoPassphraseOther_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncNoPassphraseOther_ar_light.png) |
| **SyncPassphraseNew**: The first export's screen, with words for a Sync; step 2 is unchanged (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncPassphraseNew.png) | [png](light-en/31-sync-agree-and-result-166/SyncPassphraseNew_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncPassphraseNew_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncPassphraseNew_ar_light.png) |
| **SyncProgress**: Syncing, on both phones: steps in words (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncProgress.png) | [png](light-en/31-sync-agree-and-result-166/SyncProgress_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncProgress_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncProgress_ar_light.png) |
| **SyncSaving**: Both are ready: Stop is gone (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncSaving.png) | [png](light-en/31-sync-agree-and-result-166/SyncSaving_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncSaving_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncSaving_ar_light.png) |
| **SyncDone**: Done (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncDone.png) | [png](light-en/31-sync-agree-and-result-166/SyncDone_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncDone_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncDone_ar_light.png) |
| **SyncDoneConflicts**: Done, with Conflicts under Ask me (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncDoneConflicts.png) | [png](light-en/31-sync-agree-and-result-166/SyncDoneConflicts_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncDoneConflicts_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncDoneConflicts_ar_light.png) |
| **SyncDoneNothing**: Done, with nothing new (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncDoneNothing.png) | [png](light-en/31-sync-agree-and-result-166/SyncDoneNothing_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncDoneNothing_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncDoneNothing_ar_light.png) |
| **SyncDoneOther**: Done, on the phone that updated the other one (#166) | [png](dark-en/31-sync-agree-and-result-166/SyncDoneOther.png) | [png](light-en/31-sync-agree-and-result-166/SyncDoneOther_light.png) | [png](dark-ar/31-sync-agree-and-result-166/SyncDoneOther_ar.png) | [png](light-ar/31-sync-agree-and-result-166/SyncDoneOther_ar_light.png) |

### 32-sync-when-it-stops-166 · Sync: when it stops (#166)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **SyncUpdateHere**: Different versions: this phone is the older one (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncUpdateHere.png) | [png](light-en/32-sync-when-it-stops-166/SyncUpdateHere_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncUpdateHere_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncUpdateHere_ar_light.png) |
| **SyncUpdateThere**: Different versions: the other phone is the older one (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncUpdateThere.png) | [png](light-en/32-sync-when-it-stops-166/SyncUpdateThere_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncUpdateThere_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncUpdateThere_ar_light.png) |
| **SyncCantReach**: Can't connect: the hotspot steps, and the Backup file (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncCantReach.png) | [png](light-en/32-sync-when-it-stops-166/SyncCantReach_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncCantReach_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncCantReach_ar_light.png) |
| **SyncLocalNetworkOff**: iPhone: Local Network refused (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncLocalNetworkOff.png) | [png](light-en/32-sync-when-it-stops-166/SyncLocalNetworkOff_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncLocalNetworkOff_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncLocalNetworkOff_ar_light.png) |
| **SyncLost**: Cut before both were ready (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncLost.png) | [png](light-en/32-sync-when-it-stops-166/SyncLost_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncLost_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncLost_ar_light.png) |
| **SyncLostLate**: Cut at the last moment, on the phone that scanned (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncLostLate.png) | [png](light-en/32-sync-when-it-stops-166/SyncLostLate_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncLostLate_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncLostLate_ar_light.png) |
| **SyncTooMany**: Five wrong tries (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncTooMany.png) | [png](light-en/32-sync-when-it-stops-166/SyncTooMany_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncTooMany_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncTooMany_ar_light.png) |
| **SyncDamaged**: What arrived was changed or damaged (#166) | [png](dark-en/32-sync-when-it-stops-166/SyncDamaged.png) | [png](light-en/32-sync-when-it-stops-166/SyncDamaged_light.png) | [png](dark-ar/32-sync-when-it-stops-166/SyncDamaged_ar.png) | [png](light-ar/32-sync-when-it-stops-166/SyncDamaged_ar_light.png) |

### 33-sync-lost-phone-and-new-phone-166 · Sync: a lost phone and a new phone (#166)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **PassphraseLostPhone**: Change Passphrase: I lost a phone, off until tapped (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/PassphraseLostPhone.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/PassphraseLostPhone_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/PassphraseLostPhone_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/PassphraseLostPhone_ar_light.png) |
| **RecoveryCodeNew**: Then the new Recovery Code (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/RecoveryCodeNew.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/RecoveryCodeNew_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/RecoveryCodeNew_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/RecoveryCodeNew_ar_light.png) |
| **WelcomeOther**: Welcome: a second way in (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/WelcomeOther.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/WelcomeOther_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/WelcomeOther_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/WelcomeOther_ar_light.png) |
| **NewPhoneSteps**: New phone: what to do on the other one (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/NewPhoneSteps.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/NewPhoneSteps_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneSteps_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneSteps_ar_light.png) |
| **NewPhoneConfirm**: New phone: after the scan, before the Passphrase (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/NewPhoneConfirm.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/NewPhoneConfirm_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneConfirm_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneConfirm_ar_light.png) |
| **NewPhoneDone**: New phone: done; Lock Qirsh comes next, as today (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/NewPhoneDone.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/NewPhoneDone_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneDone_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneDone_ar_light.png) |
| **NewPhoneStopped**: New phone: any stop leads back to Welcome, nothing saved (#166) | [png](dark-en/33-sync-lost-phone-and-new-phone-166/NewPhoneStopped.png) | [png](light-en/33-sync-lost-phone-and-new-phone-166/NewPhoneStopped_light.png) | [png](dark-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneStopped_ar.png) | [png](light-ar/33-sync-lost-phone-and-new-phone-166/NewPhoneStopped_ar_light.png) |

### 34-sync-copy-and-theme-additions-166 · Sync: copy and theme additions (#166)

| Screen | Dark EN | Light EN | Dark AR | Light AR |
|---|---|---|---|---|
| **ThemeAdditionsSync**: Theme additions for Sync (#166) | [png](dark-en/34-sync-copy-and-theme-additions-166/ThemeAdditionsSync.png) | [png](light-en/34-sync-copy-and-theme-additions-166/ThemeAdditionsSync_light.png) | [png](dark-ar/34-sync-copy-and-theme-additions-166/ThemeAdditionsSync_ar.png) | [png](light-ar/34-sync-copy-and-theme-additions-166/ThemeAdditionsSync_ar_light.png) |
| **SyncCopy1**: New copy, 1 of 3 (#166) | [png](dark-en/34-sync-copy-and-theme-additions-166/SyncCopy1.png) | [png](light-en/34-sync-copy-and-theme-additions-166/SyncCopy1_light.png) | [png](dark-ar/34-sync-copy-and-theme-additions-166/SyncCopy1_ar.png) | [png](light-ar/34-sync-copy-and-theme-additions-166/SyncCopy1_ar_light.png) |
| **SyncCopy2**: New copy, 2 of 3 (#166) | [png](dark-en/34-sync-copy-and-theme-additions-166/SyncCopy2.png) | [png](light-en/34-sync-copy-and-theme-additions-166/SyncCopy2_light.png) | [png](dark-ar/34-sync-copy-and-theme-additions-166/SyncCopy2_ar.png) | [png](light-ar/34-sync-copy-and-theme-additions-166/SyncCopy2_ar_light.png) |
| **SyncCopy3**: New copy, 3 of 3 (#166) | [png](dark-en/34-sync-copy-and-theme-additions-166/SyncCopy3.png) | [png](light-en/34-sync-copy-and-theme-additions-166/SyncCopy3_light.png) | [png](dark-ar/34-sync-copy-and-theme-additions-166/SyncCopy3_ar.png) | [png](light-ar/34-sync-copy-and-theme-additions-166/SyncCopy3_ar_light.png) |

## Logo and splash

### Logo concepts for Qirsh

- [Logo concept 1 · Coin ق](logo/01-logo-concepts-for-qirsh/LogoQaf.png)
- [Logo concept 2 · Q with a trail](logo/01-logo-concepts-for-qirsh/LogoTrail.png)
- [Logo concept 3 · Piastre coin](logo/01-logo-concepts-for-qirsh/LogoHole.png)
- [Logo concept 4 · Ledger Q](logo/01-logo-concepts-for-qirsh/LogoLedger.png)
- [Logo concept 5 · Two currencies](logo/01-logo-concepts-for-qirsh/LogoExchange.png)

### Splash screen · Ledger Q

- [Splash, dark (live, loops)](logo/02-splash-screen-ledger-q/SplashDark.png)
- [Splash, light (live, loops)](logo/02-splash-screen-ledger-q/SplashLight.png)
- [Splash storyboard and rules](logo/02-splash-screen-ledger-q/SplashStoryboard.png)

The chosen mark is **LogoLedger** (the Ledger Q, ADR 0029, `QirshMark` painter). The others are rejected concepts kept for the record.
