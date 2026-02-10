# Technical Note: GameBoard Double‑Tap‑Drag Zoom

This note documents the game board “double‑tap, hold, then drag” zoom interaction (Maps-style zoom) and how to tune
its feel.

## User Interaction

- Double‑tap the board and keep the finger down on the second tap.
- Drag **up/down** to zoom.
- This works alongside pinch‑to‑zoom and pan.
- Drag direction is configurable:
  - Apple Maps: swipe up = zoom in
  - Google Maps: swipe up = zoom out

## Implementation Notes

- Gesture layer: `HunterGatherers-iOS/App/UI/GameBoard/Subviews/BoardGestureView.swift`
  - `UIPinchGestureRecognizer` → pinch zoom
  - `UIPanGestureRecognizer` → pan
  - `DoubleTapDragZoomGestureRecognizer` → double‑tap‑drag zoom
- We use a custom `UIGestureRecognizer` instead of `UILongPressGestureRecognizer(numberOfTapsRequired: 2, minimumPressDuration: 0)`
  because the long-press approach is easy to “miss” `.changed` updates in practice. The custom recognizer begins on the
  second tap’s touch‑down and stays active while the finger drags.

## Zoom Mapping (Non‑Linear / Accelerating)

Double‑tap‑drag zoom is computed in “zoom levels” (log2 space), then converted to a scale factor:

1) Convert drag distance → zoom levels:

- `levels = zoomDelta / pointsPerDoubling`
- `zoomDelta = (-deltaY) * directionMultiplier`

2) Apply a power curve to accelerate with distance:

- `curvedLevels = sign(levels) * |levels|^dragCurveExponent`

3) Convert back to a zoom scale:

- `scale = 2^curvedLevels`
- `newZoom = clamp(startZoom * scale, minZoom, maxZoom)`

Key property: `|zoomDelta| == pointsPerDoubling` always yields exactly **2×** (one “doubling”) regardless of the curve.

### Current Defaults (iPhone tuning baseline)

- `pointsPerDoubling = 200` (in `BoardGestureView`)
- `dragCurveExponent = 1.8` (in `GameBoardDoubleTapDragZoomLogic`)

Approximate Apple‑direction scales for a single drag (before clamping):

| Drag (pt) | Scale |
|---:|---:|
| 50  | 1.059× |
| 100 | 1.220× |
| 150 | 1.511× |
| 200 | 2.000× |
| 250 | 2.817× |
| 300 | 4.213× (typically clamped by `maxZoom`) |

## Fine‑Tuning Guide

- `pointsPerDoubling` (sensitivity baseline):
  - Lower = faster zoom per pixel
  - Higher = slower / more precision
  - Keep this “muscle memory” constant while adjusting the curve.
- `dragCurveExponent` (acceleration):
  - `1.0` = linear in log2 space (no acceleration)
  - `> 1.0` = slower near the start, faster at larger drags
  - Practical range: ~`1.6` (gentle) → `2.2` (aggressive)

## Code Pointers

- Zoom math: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardDoubleTapDragZoomLogic.swift`
- Gesture handling + camera anchoring: `HunterGatherers-iOS/App/UI/GameBoard/Subviews/BoardGestureView.swift`
- Direction preference: `HunterGatherers-iOS/App/UI/GameBoard/DoubleTapDragZoomDirection.swift`

