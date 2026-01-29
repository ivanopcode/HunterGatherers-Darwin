# BUG-009: Multiplayer Move Delivery After Reconnect

| Field | Value |
|-------|-------|
| **ID** | BUG-009 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Open |
| **Worktree** | `HG-multiplayer-sync` (`fix/multiplayer-sync`) |
| **Created** | 2026-01-30 |

---

## Summary

Unclear what happens if a move wasn't delivered to all players before disconnect/reconnect.

---

## Current Behavior

Unknown — needs investigation.

---

## Expected Behavior

- Reconnecting client should receive all missed moves
- Command sequence should be validated
- No permanent desync should occur

---

## Investigation Questions

1. Does the reconnecting client receive missed moves?
2. Is there command sequence validation?
3. Can partial states cause permanent desync?

---

## Technical Context

- Engine tracks committed commands: `MultiplayerEngine.swift:88` -> `committedBySeq`
- Resync requests full manifest + committed log replay from seq 1
- Need to verify: resync path handles all edge cases

---

## Files

- `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`
- `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`

---

## Test Scenarios

1. Player A makes move, Player B disconnects before receiving
2. Player B reconnects — does B receive Player A's move?
3. Player A makes another move while B is disconnected
4. On reconnect, does B receive both moves in correct order?

---

## Related

- [BUG-007: Force Resync Not Working for Host](BUG-007-force-resync-host.md)

---

## Notes

Network edge cases need thorough testing.
