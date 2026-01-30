# BUG-009: Multiplayer Move Delivery After Reconnect

| Field | Value |
|-------|-------|
| **ID** | BUG-009 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-multiplayer-sync` (`fix/multiplayer-sync`) |
| **Created** | 2026-01-30 |

---

## Summary

Unclear what happens if a move wasn't delivered to all players before disconnect/reconnect.

---

## Current Behavior

Reconnects converge without permanent desync.

- If a client misses a `commandCommitted` broadcast (disconnect/reconnect churn), it requests `syncResponse(fromSeq: lastAppliedSeq + 1)` on reconnect and replays missed commands.
- If a client receives out-of-order commits, it detects the gap (`seq > lastAppliedSeq + 1`) and requests sync from the host.
- If a commit is silently missed while still connected, the host heartbeat advertises `lastAppliedSeq`; the client requests sync when it detects it is behind.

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

---

## Root Cause

When a client misses a `commandCommitted` broadcast while disconnected (or during reconnect churn), it can be behind the host even if no further commits arrive to trigger “gap detection”.

## Fix

Clients proactively request sync on reconnect when they already have a match manifest, and also request sync when host heartbeat indicates they are behind.

## Coverage

- `Modules/Multiplayer/Tests/MultiplayerCoreTests/MultiplayerEngineTests.swift`
  - `clientSyncsOnReconnectWhenHostMissesDisconnect`
  - `clientRetriesSyncRequestWhenFirstRequestIsDropped`
