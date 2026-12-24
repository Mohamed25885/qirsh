# Visual design: calm navy, dark-first, the "D · Mix" layout

Qirsh's look is fixed in docs/design/theme.md, and every screen follows it. It came from two prototype rounds (their branch was deleted on 2026-12-24) that the user reviewed on an emulator: calm and minimal, dark mode first, a navy palette (taken from the user's STEM Figma reference) with green only for good news and amber instead of red, IBM Plex Sans and IBM Plex Sans Arabic with Western digits, a month-first Home with a remaining-money line, an always-visible quick-entry bar, a floating pill navigation, and an amount-first Add Expense screen with a Category icon grid. We chose this over Material defaults because the app is used daily and abroad, where a calm, readable, distinctive look matters, and over the round-1 variants A to C because the mix kept each one's strongest part.

## Consequences

- One rule from this round is product behaviour, not just style: the app never encourages spending more (see GLOSSARY Catch-up).
- The prototype code is reference only and is never merged. The real theme and shared widgets are built test-first in the Design system ticket.
