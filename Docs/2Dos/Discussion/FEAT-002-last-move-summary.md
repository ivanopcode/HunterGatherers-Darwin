# FEAT-002: Last Move Summary Notification

| Field | Value |
|-------|-------|
| **ID** | FEAT-002 |
| **Type** | Feature |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-turn-feedback` (`feat/turn-feedback`) |
| **Created** | 2026-01-30 |

---

## Summary

Display natural language description of each player's previous move.

---

## Two Cases

### With Points Scored
> "Alice placed a forest tile at (3, -2) and scored 8 points for closing a forest"

### Without Points Scored
> "Bob placed a river tile at (1, 4) and placed a fisherman"

---

## Technical Context

- Move data available in `GameState`: placed tile, position, meeple action, scoring results
- Need to store/generate human-readable move summary after each turn

---

## Implementation Notes

1. Create `MoveDescription` model with:
   - Player name
   - Tile type placed
   - Grid position
   - Meeple action (if any)
   - Scoring result (if any)

2. Generate description after scoring phase completes

3. Display options:
   - Toast notification
   - History panel
   - Turn indicator area
   - Combination of above

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../State/GameState.swift`
- New: `MoveDescription` model
- New: Move history UI component

---

## Example Descriptions

| Scenario | Description |
|----------|-------------|
| Tile only | "Alice placed a river tile at (2, 1)" |
| Tile + meeple | "Bob placed a forest tile at (0, -1) and placed a gatherer" |
| Tile + score | "Alice placed a forest tile at (3, 2), closing a forest for 12 points" |
| Menhir + bonus | "Bob placed a canoe tile and scored 6 bonus points" |
| Pass | "Alice passed on meeple placement" |

---

## Related

- [FEAT-001: Turn Transition Signaling](FEAT-001-turn-transition-signaling.md)

---

## Notes

Helps players understand what happened during opponent turns, especially in async multiplayer.
