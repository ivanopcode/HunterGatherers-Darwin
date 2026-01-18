# Technical Note: GameBoard Placement Auto‑Zoom

This note documents the “zoom in on placed tile, then zoom out after the turn” camera workflow on the game board.

## UX Goal

When a player drops a tile onto the board:

1. **Zoom in** so the placed tile is centered and the tile’s width is ~**4/5 of the screen** (`0.8 * screenWidth`).
2. The player can comfortably pick a follow-up action (e.g. meeple placement) with the active tile clearly visible.
3. Once the move is committed and the game advances, **zoom back out** to the previous camera (the “observe the board” state).

Key constraints:

- No “tile flashes in two places” (board + in-hand preview).
- No brief “tile disappears” gap during multiplayer command commit / state rebuild.
- No “last-frame snap” where the camera corrects position at the end of zoom-in.
- Gestures are disabled while auto-zooming to avoid fighting the camera.

## Where It Lives (Code Pointers)

- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
  - Camera state: `zoom`, `boardOffset`
  - Zoom in: `zoomToPlacedTile(at:)`
  - Meeple-action focus (sheet-aware): `focusMeepleAction(on:)`
  - Zoom out (restore): `restoreCameraAfterTurnIfNeeded(for:)`
  - Animation engine: `animateCamera(to:offset:)`
  - Commit/preview glitch prevention: `placementOverlay`, `suppressedPreviewTileID`
- `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`
  - On `.meepleAction`, the active local client expands the sheet and sets `state.focusCoordinate` (consumed by `BoardView`).

## State & Concepts

### Camera

- `zoom`: scalar applied to tile size (Canvas draw).
- `boardOffset`: shifts the board origin (screen center) in points.

The board origin is effectively:

```
origin = (screenCenter + boardOffset)
point(coordinate) = origin + (x * tileSize * zoom, -y * tileSize * zoom)
```

### Placement Overlay vs In‑Hand Preview

To prevent visual glitches during commit:

- `placementOverlay`: draws the dropped tile above the Canvas while the authoritative placement is being committed (or while a multiplayer command is in-flight).
- `suppressedPreviewTileID`: hides the in-hand “current tile” preview until the game advances to the next tile (prevents a brief “tile appears both on board and in-hand” flash).

### Auto‑Zoom Driver

Auto-zoom is driven by `CADisplayLink` (via `DisplayLinkView`) updating `zoom` and `boardOffset` at refresh rate.

- The active animation is stored in `cameraAnimation` (from/to zoom+offset + start time).
- Retargeting mid-flight (e.g. zoom-to-drop → sheet-aware focus) replaces `cameraAnimation` with a new one starting from the current camera values.

## Lifecycle / Timeline

### 1) Drop tile (player input)

In `tileDragGesture.onEnded`:

- Store camera snapshot: `zoomReturnState = (zoom, boardOffset)`
- Start commit-safe visuals:
  - `placementOverlay = …`
  - `suppressedPreviewTileID = currentTile.id`
- Trigger zoom-in: `zoomToPlacedTile(at:)`
- Dispatch the placement action/command: `onPlaceTile(…)`

### 2) Meeple action begins (game state)

When the game enters `.meepleAction`:

- The sheet detent is expanded (active local player only).
- `state.focusCoordinate` is set to the active tile coordinate.
- `BoardView` consumes `focusCoordinate` and calls `focusMeepleAction(on:)`, which:
  - Uses the same target zoom as placement (`0.8 * screenWidth / tileSize`),
  - Centers the tile,
  - Then adjusts `boardOffset.height` so the tile remains visible **above the expanded sheet** (no late correction animation).

### 3) Commit completes (authoritative tiles update)

When the placed tile appears in `state.tiles`, `BoardView` clears `placementOverlay`.

### 4) Turn advances / next tile (game phase)

When `state.phase` transitions back to the “observe the board” phases (`.draft`, `.setup`, `.finalScoring`):

- `restoreCameraAfterTurnIfNeeded(for:)` animates back to `zoomReturnState` and clears it.
- The in-hand preview becomes eligible to show again once the camera has restored (i.e. `zoomReturnState` is cleared and no camera animation is running).

## Why Manual Tweening (Instead of `withAnimation`)

The board is rendered via immediate-mode `Canvas`, and camera values are consumed directly in drawing/coordinate math. We drive our own tween to:

- Guarantee visible animation for `zoom` + `boardOffset` changes,
- Support cancellation/retargeting deterministically,
- Match UIKit gesture smoothness by ticking at refresh rate via `CADisplayLink`.

## Debugging Checklist

If the camera snaps at the end of zoom-in:

- Ensure there is no “post-zoom” `boardOffset` adjustment running separately; the sheet-aware offset should be baked into the zoom target (`focusMeepleAction`).
- Verify the focus retarget updates the *final* zoom target (no second correction pass after the zoom completes).
