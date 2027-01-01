# Icon set

All icons use one grid and one visual language.

- **Symbolic UI icons** (`*.svg` in the root folder, 24x24 viewBox): Lucide icons
  (https://lucide.dev, ISC license, see `LICENSE-Lucide.txt`), exported with a
  white stroke so they can be tinted to the current OS surface color at runtime.
  Nothing is baked to a light or dark color.
- **Application icons** (`os/<profile>/<app>.svg`, 64x64 viewBox): rounded-square
  tiles with a centered Lucide glyph. Tile geometry, padding and glyph transform
  are identical for every app and every OS profile; only corner radius and gloss
  differ per OS. Gradient stops are chosen so white glyphs keep at least a
  4.5:1 contrast ratio on every stop.
- `win_start.svg` is a four-pane Windows logo, `mac_apple.svg` uses the Apple
  logo path from Simple Icons (CC0 1.0, trademark of Apple Inc.), and the
  macOS traffic-light buttons are custom SVG shapes.
- `browser_offline.svg` is a pre-colored 64x64 illustration shown on the light
  browser error page.

Import settings rasterize every SVG at `svg/scale=3.0` with mipmaps enabled, so
icons stay sharp at any UI scale and while the macOS Dock magnifies them.
