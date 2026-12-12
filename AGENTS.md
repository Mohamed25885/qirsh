# Qirsh

Local-first, end-to-end encrypted Flutter expense tracker (daily + travel mode).

## Working rules

- **Write every decision down.** A decision that's hard to reverse goes in `docs/adr/` as an ADR, and every new or changed term goes in `GLOSSARY.md`, at the moment it's made, not later.
- **Test-driven.** Write a failing test first, then the code that makes it pass, one small slice at a time.
- **Ask when something is unclear** instead of assuming.
- **All UI follows `docs/design/theme.md`**: colours, fonts, components, layouts and copy rules. If a screen needs something it doesn't cover, extend the theme doc in the same PR.
- Run Flutter and Dart through fvm (`fvm flutter`, `fvm dart`). The project is pinned to Flutter 3.50.3.
- **One ticket = one branch = one PR.** Name the branch `ticket/<issue#>-<slug>`, base it on `main`, and have the PR say `Closes #<issue#>`. The user merges PRs. Never merge one yourself, and don't start a ticket until its blockers are merged into `main`.
- Each ticket goes through: implement test-first, then `/code-review`, then fix and review again until clean, then open the PR.

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues on `Mohamed25885/qirsh`, via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
