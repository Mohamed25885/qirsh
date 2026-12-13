# The motion layer draws its own screen transition

**Status:** accepted (2026-12-14). Built in #47.

- **A custom `MotionPageRoute`, not the `animations` package's SharedAxisTransition.** The board (CompMotion) says the new screen slides **24 px** from the end and mirrors in Arabic. The package fixes the distance at 30 px and does not mirror for right-to-left. The route is a `MaterialPageRoute` that draws the slide itself (24 px, 300 ms, emphasized curves both ways). Every app route is a `MotionPageRoute`; a bare `MaterialPageRoute` is a bug.
- **iOS keeps the native swipe.** On iOS the route defers to Cupertino's transition, which carries the edge back-swipe gesture. Redrawing it would lose the swipe, and iOS users expect it. Android and the rest get the 24 px slide. Reduce motion still wins: durations are zero, so nothing visibly moves, and the swipe still works.
- **The `animations` dependency stays, for `PageTransitionSwitcher`.** Tab content fades through with it (old content out, then new in, so totals never blend). Its `FadeThroughTransition` fixes the scale at 0.92, so the switcher is kept and the fade-through inside it is our own, scaling from the board's 0.98.
- **A new Entry counts as "recent" for 2 seconds** (`Motion.recentEntryWindow`). The feed is rebuilt often (streams, tab switches, reopening the screen), and an Entry stays "added" in `EntryChanges` for longer (2.5 times the window, long enough to outlive Undo's wait). Without the window, a row would drop in and glow again each time the feed rebuilt, or whenever the user came back to Entries. Inside it the row animates once (`NewEntryRow` plays only once), and after it the Entry is just a row. A deleted Entry slides out under the same rule.

## Not decided here

Bars and the Daily Budget ring fill over `Motion.fill` (600 ms) when they arrive (#15, #13). The constant exists; nothing uses it yet.
