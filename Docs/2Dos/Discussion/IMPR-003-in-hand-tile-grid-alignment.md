# IMPR-003: In-Hand Tile Grid Alignment

| Field | Value |
|-------|-------|
| **ID** | IMPR-003 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-meeple-ux` (`fix/meeple-ux`) |
| **Created** | 2026-01-30 |

---

## Summary

The tile "in hand" (drawn from deck) should display at grid coordinates to prevent visual jump when dragging.

---

## Current Behavior

- Tile appears at arbitrary position
- First drag movement causes tile to "snap" to grid alignment
- Tile rotation controls may be obscured by bottom sheet

---

## Expected Behavior

- In-hand tile rendered at valid grid coordinate
- Positioned slightly above center to avoid bottom sheet overlap
- Tile rotation controls remain accessible
- No visual jump on first drag

---

## Technical Context

- Deck display: `DeckStackView.swift:64-67`
- Current tile stored in `GameState.currentTile`
- Tile size and grid alignment handled in board rendering

---

## Implementation Notes

1. Calculate initial grid position for in-hand tile:
   - Find a valid empty slot near center of visible area
   - Or use a fixed "staging" position above the board

2. Render tile at grid-aligned coordinates from the start

3. Ensure position doesn't overlap bottom sheet controls

4. Consider: Should tile "float" above board or appear at actual grid position?

---

## Files

- `HunterGatherers-iOS/App/UI/GameBoard/Subviews/DeckStackView.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- `Modules/HunterGatherersCore/GameLoopSources/.../State/GameState.swift`

---

## Related

- [IMPR-006: Hide In-Hand Tile at High Zoom](IMPR-006-hide-in-hand-tile-zoom.md)

---

## Notes

Small polish improvement that makes the dragging experience smoother.
