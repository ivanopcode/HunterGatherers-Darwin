# IMPR-002: Camera Follow for Opponent Moves

| Field | Value |
|-------|-------|
| **ID** | IMPR-002 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-camera-system` (`feat/camera-system`) |
| **Created** | 2026-01-30 |

---

## Summary

When opponent places a tile, animate camera to show the placement location.

---

## Current Behavior

Unknown if camera moves to show opponent's tile placement. Needs verification.

---

## Expected Behavior

1. On receiving opponent's move, smoothly pan/zoom to show placed tile
2. Brief pause to let user see placement (1-2 seconds)
3. Then zoom back or stay (based on user preference)

---

## Technical Context

- Camera management in `GameBoardView.swift`
- `GameBoardCameraReturnLogic.swift` handles zoom return
- Opponent moves arrive via multiplayer saga

---

## Implementation Notes

1. Hook into opponent move reception in multiplayer saga
2. Trigger camera animation to opponent's tile position
3. Add brief delay before returning camera
4. Respect auto-zoom preference (if disabled, don't follow)

---

## Files

- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardCameraReturnLogic.swift`
- `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`

---

## Related

- [IMPR-001: Auto-Zoom Toggle in Settings](IMPR-001-auto-zoom-toggle.md)
- [FEAT-001: Turn Transition Signaling](FEAT-001-turn-transition-signaling.md)

---

## Notes

Important for multiplayer — players should see where opponent placed their tile.
