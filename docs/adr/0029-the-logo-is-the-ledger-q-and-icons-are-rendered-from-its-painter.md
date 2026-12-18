# The logo is the Ledger Q, and the icons are rendered from its painter

**Status:** accepted (2026-12-18). Built in #60.

- **The Ledger Q.** The user picked it from the canvas page "Logo concepts": four rounded lines like a ledger page (the middle one picked out) and a tail that makes them a Q. Geometry, colours and sizes are in theme.md, "Brand".
- **One geometry, drawn in code.** `QirshMark` is a `CustomPainter` on a 100 box: no image, so it is sharp at any size and takes the theme's colours. The launcher icons and the splash images are not drawn separately: `test/tool/render_brand_test.dart` renders PNGs from the same painter into `assets/brand/`, and `flutter_launcher_icons` and `flutter_native_splash` (dev dependencies) turn those into the platform files. Change the geometry once and re-run the tool and both generators. The handoff SVGs stay in `assets/brand/` as reference copies and are not used by the build.
- **The tool is a tagged-by-define test, not a `dart run` script.** The painter needs `dart:ui`, which plain Dart cannot load. It runs only with `--dart-define=BRAND=true`; the PNGs it writes are committed so a normal build needs no step.
- **Two icon sources.** iOS wants an opaque square and rounds it itself, so it gets a full-bleed navy-06 square. Android before 8.0 has no adaptive icon and gets the squircle (rx 23) with transparent corners. `flutter_launcher_icons` insets the adaptive layers 16% on each side, so the foreground and monochrome PNGs are drawn as that inner square: the mark lands at the handoff SVG's place, inside the 66 dp safe zone.
- **The splash is a state that lives and dies with the process.** `splashPendingProvider` is true until the splash hands off, once per process, so a resume (the same process) never shows it. It waits for `appReadyProvider` (settings loaded) and never adds a delay: it holds on its finished frame if the app is late, and finishes drawing if the app is early. Under Reduce motion the mark shows at once (identical to the native splash, so there is no flash), the wordmark and note fade in over 200 ms, and the usual hold and 200 ms fade-through follow. Tests skip it through `makeContainer` (`splash: false` by default).
- **The native splash and the animated one share a spot.** Both put the middle of what the mark covers on the middle of the screen, the native image 160 dp wide for the 100 box.
- **The App Lock hand-off is left for #17.** A Hero from the splash mark into the lock icon belongs to the lock screen; the splash has a `// shortcut:` note where it plugs in.

## Alternatives not taken

- **SVG assets through `flutter_svg`:** a new runtime dependency for one mark, and a second source of geometry.
- **Hand-exported PNGs:** they drift from the in-app mark the first time someone nudges a line.
