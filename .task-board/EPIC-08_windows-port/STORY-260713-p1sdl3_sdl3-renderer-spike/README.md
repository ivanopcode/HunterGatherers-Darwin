# Phase 1 — SDL3 renderer bootstrap (go/no-go spike)

## Description
Bring up an SDL3 window + game loop + input, SDL3_image SVG rasterization (`IMG_LoadSizedSVG_IO`),
and SDL3_ttf text. This is a spike behind an explicit go/no-go gate, not an irreversible renderer
commitment. Add Skia only against a specific Canvas effect SDL cannot reproduce.

## Acceptance Criteria (go/no-go)
- SDL3 + SDL3_image + SDL3_ttf build and DLL-package cleanly on Windows.
- An SVG tile renders at several sizes, with rotation and alpha/clipping.
- The full 95-tile board pans/zooms smoothly.
- Unicode text input + IME and keyboard focus work.
- HiDPI and window resize behave; a credible accessibility strategy exists.
- Exit: criteria met, or a documented pivot to Option B/C.
