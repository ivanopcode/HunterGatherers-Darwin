# IMPR-001: Auto-Zoom Toggle in Settings

| Field | Value |
|-------|-------|
| **ID** | IMPR-001 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-camera-system` (`feat/camera-system`) |
| **Created** | 2026-01-30 |

---

## Summary

Add user preference to enable/disable automatic camera zoom to placed tiles.

---

## Current Behavior

Camera always auto-zooms to newly placed tile, then returns to overview position.

---

## Expected Behavior

User can toggle auto-zoom behavior in settings:
- **On (default):** Camera zooms to tile, then returns
- **Off:** Camera stays at current position/zoom

---

## Technical Context

- Camera logic: `GameBoardView.swift:18-72`
- Zoom to tile, return via `zoomReturnState` (line 57)
- Settings system: needs investigation for existing preferences infrastructure

---

## Implementation Notes

1. Add `autoZoomEnabled: Bool` to user preferences
2. Check preference before triggering zoom animation
3. Add toggle in settings UI

---

## Files

- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardCameraReturnLogic.swift`
- Settings/preferences storage

---

## Related

- [IMPR-002: Camera Follow for Opponent Moves](IMPR-002-camera-follow-opponent.md)
- [IMPR-009: Skip Auto-Zoom When No Valid Moves](IMPR-009-skip-auto-zoom-no-moves.md)

---

## Notes

Some players prefer manual camera control. Respecting this preference improves UX.
