# FEAT-004: Undo Functionality

| Field | Value |
|-------|-------|
| **ID** | FEAT-004 |
| **Type** | Feature |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-game-persistence` (`feat/game-persistence`) |
| **Created** | 2026-01-30 |

---

## Summary

Allow players to undo tile placement before confirming meeple action.

---

## Scope

### Undoable Actions
- Tile placement (before meeple phase)
- Tile rotation
- Meeple placement (before confirming turn)

### NOT Undoable
- Confirmed turns
- Opponent moves
- Actions after command is sent in multiplayer

---

## Technical Context

- Currently no undo logic exists
- Turn flow: draft -> placement -> meepleAction -> scoring -> advanceTurn
- Could checkpoint state at phase transitions
- Multiplayer consideration: only allow undo before command is committed/sent

---

## Implementation Notes

### State Checkpointing

1. Save state snapshot at:
   - Start of turn (tile drawn)
   - After tile placement confirmed

2. Restore to checkpoint on undo

### UI

- Add undo button during placement and meeple phases
- Disable/hide after turn is confirmed
- In multiplayer, disable after command is sent

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../State/GameState.swift`
- `Modules/HunterGatherersCore/GameLoopSources/.../Sagas/GameLoopSaga.swift`
- UI: Add undo button to turn controls

---

## State Machine

```
[Turn Start] --draw--> [Tile In Hand]
                            |
                       place tile
                            |
                            v
                    [Tile Placed] <--undo-- [Meeple Phase]
                            |                    |
                       confirm               place/pass
                            |                    |
                            v                    v
                    [Meeple Phase]        [Turn Confirmed]
                                               |
                                          (no undo)
```

---

## Multiplayer Considerations

- Undo only allowed before command is sent to other players
- Once command is committed, undo is not possible
- UI should clearly indicate when undo is no longer available

---

## Related

- None

---

## Notes

Standard board game feature — helps with misclicks and "thinking out loud" during placement.
