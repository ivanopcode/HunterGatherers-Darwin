# IMPR-009: Skip Auto-Zoom When No Valid Moves

| Field | Value |
|-------|-------|
| **ID** | IMPR-009 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-camera-system` (`feat/camera-system`) |
| **Created** | 2026-01-30 |

---

## Summary

If the drawn tile has no valid placement positions, don't trigger auto-zoom animation.

---

## Current Behavior

Unknown — may zoom even when tile is unplaceable. Needs verification.

---

## Expected Behavior

1. Detect when drawn tile has no valid placement positions
2. Skip auto-zoom animation
3. Immediately show "discard tile" UI or message

---

## Technical Context

- Tile placement validation happens in `PlacementValidator`
- Valid positions calculated before allowing placement
- Auto-zoom triggered after tile is drawn

---

## Implementation Notes

1. After drawing tile, calculate valid placement positions
2. If count == 0:
   - Skip auto-zoom
   - Show "No valid placements" message
   - Offer discard option
3. If count > 0:
   - Proceed with normal auto-zoom flow

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Logic/PlacementValidator.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- `Modules/HunterGatherersCore/GameLoopSources/.../Sagas/GameLoopSaga.swift`

---

## Related

- [IMPR-001: Auto-Zoom Toggle in Settings](IMPR-001-auto-zoom-toggle.md)

---

## Notes

Edge case that happens occasionally — unplaceable tiles should be handled gracefully.
