# Double-tap + drag to zoom

## Description
Implement map-like double-tap + drag up/down to zoom in/out on the game board, respecting the zoom direction setting.

## Scope
GameBoardView gesture layer (SwiftUI). Add a double-tap then vertical drag gesture that adjusts camera zoom continuously, clamped to existing min/max. Must not interfere with tile drag, pan, or pinch zoom.

## Acceptance Criteria
- On iOS, user can double-tap then drag vertically to zoom in/out smoothly (no jump).
- Drag direction (up/down) mapping respects the user setting from TASK-260210-2hnrqz.
- Existing gestures still work: pinch zoom, one-finger pan, tile drag/placement.
- Zoom delta is clamped to existing limits and cancels cleanly if another gesture takes over.
- Manual QA: verify on iPhone + iPad simulators that double-tap-drag does not accidentally place/drag a tile.
