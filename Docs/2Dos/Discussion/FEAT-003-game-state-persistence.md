# FEAT-003: Game State Persistence

| Field | Value |
|-------|-------|
| **ID** | FEAT-003 |
| **Type** | Feature |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-game-persistence` (`feat/game-persistence`) |
| **Created** | 2026-01-30 |

---

## Summary

Save and restore game state across app restarts.

---

## Two Modes

### Hotseat (Pass-and-Play)

- Save full `GameState` to local storage
- Restore on app launch if incomplete game exists
- Offer "Continue" or "New Game" choice

### Multiplayer

- Already has command log in `MultiplayerEngine`
- Need to persist `committedBySeq` locally
- On reconnect, replay from persisted commands + fetch missing from network

---

## Technical Context

- `GameState.swift:86` has `snapshot()` method — currently not persisted
- No `Codable` conformance on `GameState` currently
- Multiplayer uses SharePlay — may need local command cache

---

## Implementation Notes

### Hotseat Persistence

1. Add `Codable` conformance to `GameState` and dependencies
2. Save to `UserDefaults` or file on each turn completion
3. On app launch, check for saved game
4. Present restore dialog if found

### Multiplayer Persistence

1. Persist command log to local storage
2. On reconnect, load persisted commands
3. Request missing commands from network
4. Replay all commands to rebuild state

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../State/GameState.swift`
- `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`
- New: Persistence service

---

## Data to Persist

### Hotseat
- Full `GameState` snapshot
- Player information
- Board state (placed tiles, topology)
- Current turn/phase
- Scores

### Multiplayer
- Command log (`committedBySeq`)
- Last applied sequence number
- Session identifier

---

## UI Flow

```
App Launch
    |
    v
Saved Game Exists?
    |
   Yes --> Show Restore Dialog
    |           |
    |          Yes --> Load saved state
    |           |
    |          No --> Clear saved state, show main menu
    |
   No --> Show main menu
```

---

## Related

- [BUG-009: Multiplayer Move Delivery After Reconnect](BUG-009-multiplayer-reconnect.md)

---

## Notes

Critical for good user experience — games shouldn't be lost on app termination.
