# Fonts are bundled as plain font assets, not through google_fonts

IBM Plex Sans and IBM Plex Sans Arabic ship inside the app as `.ttf` files under `assets/fonts/`, declared in pubspec's `fonts:` section, taken from IBM's own Plex releases on GitHub with their OFL licence beside them. The theme uses Plex Sans as the font family and Plex Sans Arabic as its fallback, so Arabic letters come from the Arabic face and digits and Latin from the Latin one, in either language. This replaces the "via google_fonts" line of the Design system ticket. We chose it because the app must work offline and never phone home: with plain assets there is no runtime fetching to switch off, no extra package, and nothing to go wrong if the setting is forgotten.

## Consequences

- Only the weights the design uses are bundled: Light (300, the hero figure) to Bold (700). A new weight means adding its files.
- The bundled fonts add about 2 MB to the app.
- A test checks every declared font file exists, that the licence is there, and that google_fonts is not a dependency.
