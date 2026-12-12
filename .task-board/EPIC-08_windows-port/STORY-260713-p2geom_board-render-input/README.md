# Phase 2 — Board rendering + input (geometry extraction)

## Description
Extract the board math (`GameBoardLogic` + camera/zoom + `BoardGestureMath`) onto a Foundation-only
`BoardGeometry` module shared with the Apple renderer. Port the board draw logic to SDL3; implement
pan/zoom/place/rotate via mouse+keyboard; drive it from `GameState.snapshot()` per §4B.

## Acceptance Criteria
- `BoardGeometry` is Foundation-only (no CoreGraphics/SwiftUI); the Apple build reuses it and stays green.
- A playable hot-seat board on Windows: place/rotate/confirm tiles, meeples/huts, smooth camera.
- Board state is read-only from the authoritative snapshot; mutations dispatched as Relux effects.
