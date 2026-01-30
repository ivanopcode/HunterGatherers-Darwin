# BUG-001: Final Scoring Not Working

| Field | Value |
|-------|-------|
| **ID** | BUG-001 |
| **Type** | Bug |
| **Priority** | Critical |
| **Status** | Complete |
| **Worktree** | `HG-final-scoring` (`fix/final-scoring`) |
| **Created** | 2026-01-30 |

---

## Summary

After the final turn, the game transitions to scoring state but scores are not calculated.

---

## Current Behavior

Game transitions to `.finalScoring` phase but no points are awarded for incomplete features.

---

## Expected Behavior

- River systems with huts should score (fish count)
- Grasslands should score based on lying tribesman majority (animals x point values)
- All meeples should be returned to players

---

## Technical Context

- Final scoring entry point: `GameLoopSaga.swift:843` -> `startFinalScoring()`
- Scorer implementation: `FinalScorer.swift:12-24`
- Scores river systems (line 15) and grasslands (lines 17-21)

**Investigation Questions:**
- Is the saga reaching `startFinalScoring()`?
- Are `ScoringAssignment`s being generated?
- Is the reducer applying them?

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../Sagas/GameLoopSaga.swift`
- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/FinalScorer.swift`

---

## Reproduction Steps

1. Play a complete game until all tiles are placed
2. Observe game transitions to final scoring phase
3. Notice that incomplete features are not scored

---

## Related

- None

---

## Notes

This is the most critical bug — core gameplay scoring is broken at end of game.

### Fix

- Apply `FinalScorer` results to game state, clear scored occupants, return all pieces to inventories, and emit score events when entering final scoring.
