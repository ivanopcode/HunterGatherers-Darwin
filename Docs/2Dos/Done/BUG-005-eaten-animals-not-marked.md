# BUG-005: Eaten Animals Not Visually Marked

| Field | Value |
|-------|-------|
| **ID** | BUG-005 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-visual-polish` (`ui/visual-polish`) |
| **Created** | 2026-01-30 |

---

## Summary

When a hunting trap tile is placed, animals killed by tigers are not visually struck through on the board.

---

## Current Behavior

Animals remain visually intact after trap placement. Unknown if they're excluded from final scoring calculation.

---

## Expected Behavior

- Tigers "eat" deer (1 tiger removes 1 deer)
- Eaten deer should be visually crossed out or marked on the board
- Final grassland scoring must exclude eaten deer

---

## Technical Context

- Trap resolution: `MenhirActionResolver.swift:10-16` -> `resolveHuntingTrap()`
- Final scoring deer reduction: `FinalScorer.swift:80` -> `remainingDeer = max(0, deer - tigers)`
- Tiger award: 0 points (line 69)
- **Missing:** Visual layer feedback for eaten animals

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/MenhirActionResolver.swift`
- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/FinalScorer.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/` (visual rendering)

---

## Implementation Notes

Need to:
1. Track which animals are "eaten" in game state
2. Render eaten animals with strikethrough/X overlay
3. Verify final scoring correctly excludes eaten deer

---

## Reproduction Steps

1. Create a grassland with deer and tigers
2. Place hunting trap menhir tile
3. Observe that deer are not visually marked as eaten
4. At game end, verify if scoring excludes them correctly

---

## Related

- None

---

## Notes

Two issues to verify:
1. Visual feedback (definitely missing)
2. Scoring correctness (needs verification)
