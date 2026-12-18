# Qirsh theme and UI rules

**Every screen follows this file.** It's the single reference for how Qirsh looks and talks. The approved prototype lives on the `prototype/ui` branch (variant **D · Mix**, commit cf3ecc3), and ADR 0013 records why. When a screen needs something this file doesn't cover, add it here first, in the same PR.

## Feel
Calm and minimal. Lots of space, one strong number per screen, quiet colours. Dark mode is first-class and designed first; light mode must work equally well.

## Colour

Palette: a navy ramp, with green for good news only, and amber instead of red.

| Token | Hex | Use |
|---|---|---|
| navy-01 | #CDD3E3 | light containers |
| navy-02 | #ABB6D0 | light containers, dividers on dark |
| navy-03 | #8191B8 | accents on dark |
| navy-04 | #576CA0 | accents on dark |
| navy-05 | #2D4889 | — |
| **navy-06** | **#032371** | **primary (light theme)**, primary buttons |
| navy-07 | #031D5E | dark: surfaceContainerHigh |
| navy-08 | #02174B | dark: surfaceContainer |
| navy-09 | #021239 | dark: cards (surfaceContainerLow) |
| navy-10 | #010C26 | dark: surface |
| navy-11 | #010717 | dark: deepest background |
| light-blue | #86A0FA | charts, progress bars, the Daily Budget ring, primary text accents on dark |
| green | #1E9E1E (light tint #D2ECD2) | **only** Income, Refunds, "saved", "under budget", "on track" |
| green-dark | #177A17 | green **text** on light surfaces (#1E9E1E is only about 3.3:1 there, this is 5.4:1); fills keep green |
| amber | #E0A23B | over a Category Limit or over the Daily Budget; form errors on dark |
| amber-dark | #8F5F00 | form errors on light (the `error` role): amber is only 2:1 on light surfaces, this is 5.4:1, above the WCAG AA 4.5:1 |
| neutral text | #F5F5F5 / #0A0A0A on dark / light; muted #7B8085 (dark) and #666666 (light) | |
| light surfaces | #FDFDFD surface, #F5F5F5 / #F0F1F5 / #E9EBF2 containers | |

ColorScheme roles (lib/core/theme.dart sets every role by hand, never from a seed):

| Role | Dark | Light |
|---|---|---|
| primary / onPrimary | light-blue / navy-10 | navy-06 / white |
| primaryContainer / on | navy-06 / #F5F5F5 | navy-01 / navy-09 |
| secondary | navy-03 | navy-05 |
| secondaryContainer / on (selected chips and segments) | navy-07 / #F5F5F5 | navy-01 / navy-09 |
| tertiary (good news) | green | green |
| error / onError (form error text) | amber / #0A0A0A | amber-dark / white (amber stays too pale for text on light) |
| errorContainer / on | amber / #0A0A0A | amber / #0A0A0A |
| surface | navy-10 | #FDFDFD |
| surfaceContainerLowest / Low / (default) / High / Highest | navy-11 / navy-09 / navy-08 / navy-07 / navy-06 | white / #F5F5F5 / #F0F1F5 / #E9EBF2 / navy-01 |
| outline (field and chip borders) | navy-02 | navy-02 |
| outlineVariant (dividers) | navy-07 | navy-01 |

Rules:
- **No red and no pink, anywhere**: badges, errors on money, charts, the dashed line. Over budget is amber, which stays calm.
- Category colours are soft and fixed per built-in Category (see the prototype's category list). They appear only in the round Category icon and the charts.

## Typography
- **IBM Plex Sans** (Latin) and **IBM Plex Sans Arabic** (Arabic), bundled as plain font assets in the app, never fetched at run time (ADR 0014).
- **Western digits** by default, even in Arabic. A setting switches to Arabic-Indic (a Device preference). The date picker always shows Western digits: Material keeps its date formats once loaded, so it cannot follow the setting.
- **Hero money**: a big light-weight (w300) number, 52, a smaller currency code before it, and **muted, smaller cents** at 22 (EGP **7,850**.00). On a form the amount is 56, after a filled currency pill (40 high, a ▾ when it can be changed); the pill is on the leading side, so on the right in Arabic, and the digits stay left to right.
- **Section captions**: 11, w500, UPPERCASE, muted, with letter-spacing (THIS MONTH, UPCOMING, CATEGORY, ACCOUNT). In Arabic: no letter-spacing (it breaks the joins) and w600 instead.
- **Theme text styles name the family.** A button, chip, segment or app-bar style in lib/core/theme.dart replaces the inherited style, so each one names IBM Plex Sans, or it falls back to the platform font.
- **App bar titles**: 20, w500.
- **Summary rows and segmented controls** (In · Out · Net, Daily / Calendar / Monthly, Today / Week / Month): **semi-bold (w600)**, never regular.

## Shape and spacing
- Cards and banners: radius 28. Chips and fields: radius 8–16 (12 in the app), inset grouped rows 16. Buttons are full-width pills, 52 high.
- **Chips**: outlined in navy-02, 14, text in the plain text colour. A selected chip is filled with secondaryContainer, no border, semi-bold.
- **Outlined pill**: a full-width outlined pill (navy-02 border, primary text) for a second action, such as Add Bank Account. The borderless **ghost** pill is for "Not now". A screen has at most one filled pill.
- Page padding 16–20. Generous vertical rhythm between sections.

## Components
- **Money text**: always wrapped in a left-to-right isolate, so signs never flip in Arabic. Prefer words over signs ("EGP 3,200 owed", not "−3,200"). Income shows as "+EGP 25,000" in green. A negative amount with no better word reads "EGP 12.50 below zero"; screens that have a better word ("owed", "over") add it when they are built.
- **Entry row**: a round coloured Category icon on the leading side, the **Title** (ADR 0027), then the converted amount on the trailing side, with the original amount and currency underneath, small and muted, when they differ (EGP 394.70 above USD 7.99).
- **Day group header**: the date (Today, Yesterday, Wed 9 Dec) on the leading side and the day total on the trailing side, muted.
- **Quick-entry bar**: always visible at the bottom of Home and Trip. A 48-high, fully rounded field on surfaceContainer, a muted mic, and a 48 round primary +. A text field with a placeholder example ("85 coffee cash"), a mic icon, and a round + button that opens Add Expense. It is live: the keyboard's send key reads the line and opens a quick confirm screen (ADR 0021); the mic icon focuses the field so the keyboard's own microphone dictates.
- **Floating navigation**: a pill-shaped bottom bar over the content, 16 from the edges, on surfaceContainer with a hairline outlineVariant border and no shadow. Each item is an icon over an 11 label; the selected one sits in a secondaryContainer pill, semi-bold. Home, Entries, Reports, Accounts.
- **Inbox banner**: "3 Pending · Review" as a full-width navy-06 card, radius 28, both semi-bold; Review is light-blue on dark and white on light. No chevron.
- **Inbox**: one inset card per Pending Entry: the Entry row, "Projected", then Discard (text) and a compact tonal Confirm on the trailing side.
- **Upcoming**: an UPCOMING caption, then one inset grouped card of rows, each with a leading icon, a semi-bold title and the date muted underneath, and the money on the trailing side. A Recurring Rule row shows the amount (a plus and green for Income) and a muted "about" when it is an estimate. A Credit Card row reads "<name> payment due" with what is owed in words, and an **I paid** text button underneath that opens the Add form as a Card Payment of that amount (ADR 0016); once the card owes nothing the row is gone. The section is hidden when nothing is coming.
- **Recurring Rules**: reached from the repeat icon in Home's app bar. A list (name, "Every month", "Next: Fri, Dec 25", amount) where each row swipes to delete, after asking (no bin on the row; there is no Rule edit screen yet, and its app bar will carry the bin when there is), and a full-width "Add Recurring Rule" pill at the bottom. The form is the Add Expense layout: amount first, Expense / Income chips, Name, an "estimate" switch, the Category grid (Expense only), Account chips, "Every N" with Days / Weeks / Months / Years chips, "Remind me" chips (Off, On the day, 1, 3, 7 days before) and a First date row. An estimated Pending Entry says "Projected · estimate" in the Inbox, and Confirm opens a small dialog asking for the real amount.
- **Account chips**: horizontal, outlined, icon plus name plus balance. A Cash Wallet chip opens the wallet card.
- **Chip rows** (ChipRow): every sideways row of chips reaches the screen edges, starts its chips at the page padding (start and end, so it works in Arabic), spaces them 8 apart and fades softly where chips run under the edge. Account chips are in one fixed order (currency, type, name) in every language.
- **Pinned bars** (Save, the quick-entry bar): the content above fades out over 24 (BottomFade) instead of a hard edge, and every scroll view has enough bottom padding that its last row scrolls fully clear of the fade.
- **Display Currency line** (DisplayCurrencyLine): "≈ USD 645", muted, 13, rounded to whole units, one space, no cents, in a left-to-right isolate. Under a total, 6 below it.
- **BigMoney**: the one strong, read-only number of a screen. Light (w300) figure, left-to-right isolate, code and cents muted and about 0.42 of the figure (52 → 22, 34 → 14, 28 → 12). `BigMoney(money, size: 52)`; Home's hero and the quick confirm amount use it. HeroAmountField is its editable twin.
- **PillButton**: the full-width pill, 52 high, from the theme. `PillKind.primary` (filled, the screen's one), `outlined` (navy-02 border, primary text, an optional leading icon), `ghost` (a borderless text pill, 52 high, primary text, for "Not now" under the filled one) and `destructive` (amber fill, #0A0A0A text, for wiping or deleting, never red). Text buttons stay for small actions (Review, I paid).
- **SegmentedControl**: a tray (surfaceContainerLow, radius 14, 4 padding) of equal segments, 44 high overall (36 segments + 4 padding), each segment with radius 10 and a semi-bold 14 label; the selected one is filled with secondaryContainer. A disabled segment is muted. Used for Daily / Calendar / Monthly, Nights / Days, language and digits. Never Material's SegmentedButton.
- **RadioOption**: a large radio card for a choice of few (onboarding's language): radius 20, 18 across and 16 above and below, a 17 semi-bold title with an optional muted 13 line, and a 24 round mark on the trailing side. The chosen card is filled with secondaryContainer and bordered 2 in primary, with a check in a primary mark; the others are outlined 1 in `outline` with an empty ring. Reads as a mutually exclusive group, checked or not.
- **StepDots**: onboarding's progress, centred above the buttons: 8 dots 6 apart, the current one a 22-wide pill; reached steps are primary, those to come surfaceContainerHigh. Spoken as "Step 2 of 3".
- **Switch**: Material's Switch as themed (52 × 32): off is a transparent track with a 2 muted (onSurfaceVariant) outline, 3:1 against the surface, and a muted 16 thumb; on is the primary fill with an onPrimary 24 thumb. Never a bare switch in a list; use ToggleRow.
- **Badge**: Material's Badge as themed: primary on onPrimary, 20 high (a circle for one digit), 10 semi-bold, never amber: amber only means over. The Inbox count sits on the bell icon.
- **CaptionedField**: an UPPERCASE SectionCaption above a rounded (12) outlined field, a text field or a tappable picker. A form field's error is amber (2 thick, 12 text; amber-dark on light); for a picker with no validator pass `errorText`, shown under it in the same amber.
- **NavRow** and **ToggleRow**: rows of an InsetGroupedRows, 16 across, 14 above and below. NavRow: an optional leading icon, a title with an optional muted line under it, an optional muted value (one line, at most a third of the row, then an ellipsis: the title has priority and never wraps for it) and a chevron that mirrors in Arabic (no chevron for a date that opens a picker). A NavRow with `enabled: false` is for something not built yet (App Lock, Backup): the title is muted (onSurfaceVariant), taps do nothing and it is spoken as disabled (`Semantics` enabled false); give it a "Coming soon" value and no chevron. ToggleRow: the same layout with a Switch on the trailing side; tapping anywhere on the row flips it.
- **DeleteBinButton, DeletePillButton, SwipeToDelete** (canvas board CompDialogs): the three forms of Delete, all amber (`error`: amber on dark, amber-dark on light), never red. The app-bar bin is a 44 round icon button (tooltip "Delete"; disabled with a reason where a delete is impossible). The pill is an outlined 52-high amber pill with a bin icon at the end of a form ("Delete Account"). SwipeToDelete is a row that swipes toward the start (mirrored in Arabic) over an amber (`errorContainer`) background with a bin and "Delete" at the end; the row springs back and leaves when the list drops it, so a "no" costs nothing. A swipe is no use to a screen reader, so the row also exposes a custom semantics action "Delete".
- **ConfirmDialog, BlockedDialog, InputDialog** (all on `QirshDialog`, opened with `showMotionDialog`): radius 28, `surfaceContainerHigh` with a 1 `outlineVariant` border, 22 padding, a 20 medium title, a 14 line, and actions at the end that wrap under a big text size. Actions are 40-high text buttons, semi-bold, primary; Delete is amber. ConfirmDialog (`showConfirmDialog`): a question as the title, what happens to what is left, then Cancel and an amber Delete in that order (an Account's line counts its Entries: "Its 212 Entries stay in your history and keep their Account name. This can't be undone."); used for **Accounts, Debit Cards and Recurring Rules**. The three flows that use a **ConfirmSheet** instead are Category move-to, Tag delete and Default Currency change; Entries delete at once, with Undo. BlockedDialog (`showBlockedDialog`): "Settle CIB first", what to do, a 48 round amber-tint warning icon above the title, one way out ("Move money") and OK, in that order; never a Delete button. The order follows the CompDialogs board and issue #48; the DeleteAccount board draws OK first, and that one is overruled. InputDialog (`showInputDialog`): one field and one decision, with an error line under the field until the text parses (the real amount of an estimate, a typed rate, a Category name).
- **UndoSnackbar** (`showUndoSnackbar`, and `showInfoSnackbar` for a plain message): the only place a SnackBar is built. Inverse surface, 5 seconds, Undo in `inversePrimary`. After deleting from the edit screen it appears once the screen has closed and the row has left (250 ms after the pop).
- **QirshSheet** (`showQirshSheet`, canvas board CompSheets): the one scaffold of every bottom sheet, opened through `showMotionSheet` and never `showModalBottomSheet` (a test enforces it). `surfaceContainer`, radius 28 on the top corners with a 1 `outlineVariant` border (as the board draws it), a 36 × 4 `outline` grab handle 10 from the top, a 17 semi-bold title (omitted when the content has its own, as ConfirmSheet does), then the content. It stays above the keyboard and the phone's edge, scrolls its content when tall, and closes when dragged down or tapped outside. Used by CurrencySheet, CoverageSheet, the Tag picker, the Expense picker, ConfirmSheet, ActionSheet and PickerSheet.
- **ActionSheet** (`showEntryActionSheet`): opened by a long-press on an Entry row in the Entries list. Titled "title · amount"; rows 48 high with a 20 primary icon: Edit, Duplicate, Move to Trip, then a divider and Delete, last, with the amber (`error`) icon and text. Move to Trip is shown disabled (38 percent) until Trips exist. Edit opens the edit screen, Duplicate adds an Entry paid today (it drops in and glows), Delete is the swipe's delete with Undo.
- **PickerSheet** (`showPickerSheet`): a short single choice (a language, an Entries filter, a Category to move to). Rows 48 high with a 20 round radio (picked: a 6 primary ring; others: a 2 `outline` ring), an optional mark before the label. Picking closes the sheet and returns `(value: …)`, so a null value ("All") differs from closing it without a pick (null).
- **CurrencySheet** (`showCurrencySheet`): a search field first, then, with no text, a Recent caption over the currencies the user already uses (their Accounts, Default and Display Currency) and an All currencies caption over the rest; a check marks the picked one. Typing shows matches only.
- **CoverageSheet** (opened from the Coverage row of an Expense): a QirshSheet titled Coverage. A From and a To row in an inset group (the date, tapped to change), a Nights / Days segmented control, the count in words ("4 nights") centred under it, and a Done pill. A Lodging Expense starts in Nights, any other in Days (ADR 0020).
- **ConfirmSheet**: asking before deleting or wiping, as a QirshSheet (no title of its own): a round amber-tint icon beside an 18 medium title, an optional 14 message, one destructive PillButton and a Cancel text button under it. Amber, never red. `showConfirmSheet(...)` returns true only for the amber button. Used by Category move-to, Tag delete and Default Currency change only; Accounts, Debit Cards and Recurring Rules ask with a ConfirmDialog, and small decisions use the dialogs, not a sheet.
- **ColourSwatchPicker**: a caption over a grid of 6 columns of the 12 swatch colours (`swatchColours`, shared by Categories and Tags: blues, teals, greens, ambers; no red, no pink), each a 44 round swatch, 14 between rows. The chosen one has a 3 gap ring in the surface colour and a 2 ring in primary around it, and a #0A0A0A check. Each swatch is a button (`Semantics` selected, labelled with its hex). Used by Edit Category and Edit Tag.
- **IconPicker**: a caption over a 6-column grid of the 24 category icons (`categoryIcons`), 48 high, radius 12, 8 apart. An unchosen cell has a 1 `surfaceContainerHigh` outline and the text colour; the chosen one has a 2 primary outline, the Category's colour at 18 percent behind it and the icon in that colour. Never used for Tags: a Tag has no icon.
- **TagChip**: a pill (radius 999, 32 high, 44 on the Edit Tag preview) with a 1 border in the Tag's colour, the colour at 12 percent behind it, a 10 round dot in the colour and the name at 14. Used by the Tags list, the Tag picker and the Edit Tag preview. In the manage lists a row is: the chip, the Entry count muted, then a drag handle (44 round tap target) that reorders the list; on a small phone the chip shrinks with an ellipsis before the count does.
- **Settings**: reached from the gear icon in Home's app bar, beside Recurring Rules and Recently deleted; the floating nav keeps its 4 tabs. Captions with a muted hint (Money settings, Manage, This phone, Security and backup), each an inset grouped card of NavRows and ToggleRows; Digits and Theme are a SegmentedControl on a line under their title so three segments fit 320 wide. App Lock and Backup are `enabled: false` NavRows with the value "Coming soon". Location-Based Currency sits under Money settings because it syncs (the canvas drew it under This phone).
- **Manage Categories / Tags** (opened from Settings → Manage): Categories is an inset card of rows, each a 40 round icon, the name and "Built-in" or its Entry count, a drag handle, under a muted hint, with a pinned Add Category pill. Edit Category: a 72 round live preview and the name, then NAME, COLOUR, ICON, a bin in the app bar and a pinned Save. Delete Category is a ConfirmSheet-style bottom sheet: "Delete <name>?", "Move its Entries to" chips with Other preselected, "<name>'s Category Limit is removed too." and an amber "Delete and move N Entries". Tags: a Merge banner (navy card, radius 20, "work" is here twice, a Merge chip) when two Tags share a name, then the TagChip rows and a pinned Add Tag pill. Edit Tag: a TagChip preview, NAME, COLOUR, a "See its N Entries" row and a muted line that deleting only takes the Tag off its Entries.
- **Badges** (the Inbox count) are primary on onPrimary, never amber: amber only means over.
- **Upcoming rows**: the title has the row's whole width and one line; the date and the amount share the line under it.
- **Trailing amounts** in a row (Upcoming, Recurring Rules) stay on one line, "EGP 4,305.00 owed" included; a too-long one shrinks rather than wraps. "I paid" sits tight under the amount.
- **Value rows** (a label and its value, as on the quick confirm screen): the value at body size, not muted; either side wraps rather than being cut.
- **Category grid labels** may take two lines ("Travel activities"), never an ellipsis.
- **Number fields** run their digits left to right but sit at the start of the field, so on the right in Arabic, as text fields do. Amounts not being edited show grouping (50,000.00).
- **Switches**: off is an outlined, empty-looking track with a grey thumb; only on is filled (see Switch above).
  - A Credit Card's balance reads "EGP 3,200 **owed**". Any other Account below zero is allowed and shows an amber warning (a warning icon on its chip, and "Balance is below zero" on the Accounts tab), never red.
- **Add Expense**: the **amount comes first** (huge, with a currency pill), then the Expense / Income / Refund / Transfer / Exchange chips (one row that scrolls sideways on a small phone, never wraps), a **TITLE** field (required) and a multi-line, optional **DESCRIPTION** field, each an UPPERCASE caption above a normal outlined text field (ADR 0027), the **Category icon grid** (4 columns, each showing this month's spend above it), Account chips, then **inset grouped rows** (Paid Date and Local Time, Coverage, Trip, One-off, Tags, Note), with Save pinned at the bottom.
  - **Coverage** shows only on an Expense (also when editing one). The row says "Just the Paid Date" or "2 Dec – 6 Dec · 4 nights"; tapping it opens a bottom sheet with From and To rows, a Nights / Days segmented control and the count (ADR 0020). A Lodging Expense starts in Nights, any other in Days.
  - Income has no Category grid. A Refund shows the grid, or a "Refund of" row that links an Expense and hides it. A Transfer shows From and To Account chips with an External chip (never External on both sides); a Transfer into a Credit Card is a Card Payment (ADR 0016).
  - *Not built yet:* the per-Category monthly spend in the grid arrives with Entries and Budgets (#6, #15).
- **Forms**: an UPPERCASE caption above rounded outlined fields, and one full-width primary button.

## Screens (layout of record: D · Mix)
- **Home**: the month header with Today / Week / Month chips, then the hero figure, "of EGP 12,000 · ≈ USD 159", a thin progress bar, and the **remaining line** ("EGP 4,150 left · Try not to spend over EGP 218 a day to stay within budget": a cap, see Words). Then the Inbox banner, Upcoming (the next Recurring Rules and the card due date), Account chips, a 7-day mini bar strip, and the day-grouped Entries feed. Until those arrive, Home shows the hero (SPENT THIS MONTH: Money out this month in the Default Currency, read-only, with its Display Currency line; the remaining line joins it with Monthly Budgets, #15), the Account chips (a Cash Wallet reads "Cash · EGP 555.00") and a THIS MONTH group of three semi-bold rows: Money in (green, with a plus), Money out and From External. The Display Currency is chosen in Settings → Money settings (#39), not on Home.
- **Onboarding**: three steps in one screen, Back (and the phone's back) returning to the step before with the choices kept, StepDots and the screen's buttons pinned at the foot and the content above scrolling. 1 Welcome: an 88 round navy-06 coin (in both themes), "Qirsh" (34, light), one line, then a LANGUAGE caption over two RadioOptions and Continue. 2 "How do you count your money?" (26, light) with a muted line, the Default Currency field with the quick chips EGP USD EUR SAR AED under it (the suggestion line, "Suggested from your mobile network", shows between them once #21 supplies one), the Digits SegmentedControl and a Preview row with a 26 BigMoney, then Continue. 3 "Lock Qirsh?": an 88 round shield, a line, an inset card of the PIN and fingerprint rows, and "Set a PIN" (disabled, "Coming soon", until #17) over a ghost "Not now" that finishes.
- **Trip**: the flag, title and switcher, a compact Daily Budget ring with the Catch-up or saved line, the day bars against a dashed Daily Budget line, today's Entries with the local currency underneath, the overview rows, and a Cash Wallet chip.
- **Trip controls**: "✈ New Trip" or an Upcoming-trip card on Home. A "✈ Vietnam · Day 4" pill on Home while a Trip is active. Trip mode has a Home button and a menu with "Pause Trip mode" and "End trip now".
- **Entries**: In · Out · Net (semi-bold), then Daily / Calendar / Monthly.
  - Then a search field, filter chips (Type, Account, Category, Tag; each opens a list with "All" first), and the day-grouped feed: a DayGroupHeader with what was spent that day, then EntryRows. A Category the user added has the same round icon as every other user Category (a label, in blue). Income and Refunds show a green plus.
  - *Not built yet:* Calendar and Monthly are shown but disabled until Reports; only Daily works.
  - Tapping a row edits it; the edit screen's bin deletes it and offers Undo. Deleted Entries are under the history icon, "Recently deleted", for 30 days, each with Restore (ADR 0019).
- **Reports**: a category donut with the icons around the ring and the total in the centre, Category rows with limit bars and %, and money in vs out over 6 months.

## Motion
Calm and quick: things move to show where they came from, never to entertain. Layout of record: the canvas board CompMotion. The code is `lib/core/motion/`.
- **Reduce motion wins.** When the system's `disableAnimations` is on, every animation is off: zero durations and no transforms (a screen opens, a sheet appears, a number changes at once). One helper, `Motion.off` / `Motion.duration`, decides this, and every motion asks it.
- **Durations**: 200 ms (a choice, tab content, a dialog, a sheet closing), 250 ms (the nav pill, a new Entry dropping in, a deleted row leaving), 300 ms (a screen or sheet opening), 600 ms (bars filling). A new Entry's glow takes 1.2 s.
- **Curves**: standard (moving between places), emphasized decelerate (things arriving: a new Entry, a dialog), standard accelerate (things leaving). Screens and sheets are "emphasized": emphasized decelerate in, emphasized accelerate out. No bounce, no overshoot, no shadows.
- **Screens** use the Shared axis X transition (`MotionPageRoute`): the new screen slides 24 from the end and fades in over 300 ms, mirrored in Arabic, and Back reverses it. Every app route is a `MotionPageRoute`; never a bare `MaterialPageRoute`. On iOS it keeps Cupertino's slide and edge back swipe (ADR 0028). (The `animations` package's own SharedAxisTransition fixes 30 px and doesn't mirror, so the route draws it; tab content fades through with the package's PageTransitionSwitcher, scaling from 0.98 as the board shows, not the package's fixed 0.92.)
- **Tabs**: the floating nav pill slides to the tab (250 ms) and the content fades through, out then in (200 ms), so totals never blend.
- **Choices**: a SegmentedControl's selected fill slides (200 ms). Sections that come and go (the Category grid for Income) fold their height with `Fold` (AnimatedSize, 200 ms).
- **A new Entry** drops into its day from above (250 ms) and its row glows primary at 15%, fading over 1.2 s. **A deleted Entry**'s row slides toward the end and its space closes (250 ms); the Undo snackbar comes after (ADR 0019).
- **Reorder** (Categories, Tags): the lifted row scales to 1.02 with a primary outline and no shadow.
- **Sheets** slide up over 300 ms and leave over 200 ms as the scrim fades. **Dialogs** fade in from 94% scale over 200 ms. Open them with `showMotionSheet` and `showMotionDialog`, not `showModalBottomSheet` and `showDialog`.
- **Numbers and bars**: bars (and the Daily Budget ring) fill once, over 600 ms, when a screen opens. This applies when the bars and the ring arrive (#15, #13); `Motion.fill` is the constant those tickets use. Hero numbers cross-fade when they change (`CrossFade`, built into `BigMoney`) and never count up.

## Words (copy rules)
- **Never encourage spending.** Under budget shows "USD 18 saved so far · on track", never "you can spend more". Catch-up only ever suggests spending **less**.
- **Home's per-day line is a cap.** It stays, worded as a limit and never as permission to spend: "Try not to spend over EGP 218 a day to stay within budget", not "about EGP 218/day". It ships with Monthly Budgets (#15). (User decision, 2026-12-13.)
- **Approved Arabic terms** (user decision, 2026-12-13), also in GLOSSARY.md, and in ar.json once a screen uses them: رصيد الأيام (Daily Pool), شطب (Write-off), التكلفة الحقيقية (True Cost), رمز الاسترداد (Recovery Code), استيراد مع دمج / استيراد مع استبدال (Merge Import / Replace Import).
- Use GLOSSARY.md terms in the UI (Pending, Inbox, Cash Wallet, Daily Budget, and so on), translated consistently in en.json and ar.json.

## Right-to-left
- Every screen is checked in Arabic RTL and at text scale 1.3, with no overflow.
- Directional icons mirror. Charts keep time running in reading direction (day 1 on the right in Arabic).
- **The Daily Budget ring does not mirror**: it fills clockwise in both languages (#13). (User decision, 2026-12-13.)
