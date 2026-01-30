# BUG-007: Force Resync Not Working for Host

| Field | Value |
|-------|-------|
| **ID** | BUG-007 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-multiplayer-sync` (`fix/multiplayer-sync`) |
| **Created** | 2026-01-30 |

---

## Summary

Force resync functionality doesn't work when triggered by the host player.

---

## Current Behavior

When the host triggers force resync, peers may receive a sync snapshot, but the host’s own local game loop state is not rebuilt.

---

## Expected Behavior

Force resync should rebuild game state from committed command log, even for host.

---

## Open Question

Is this by design (host is source of truth) or a bug?

If by design, host should have alternative way to recover from corrupted state.

---

## Technical Context

- Resync detection: `MultiplayerEngine.swift:115` checks `cachedAppliedCommandsHash`
- Resync event: `MultiplayerEngine.swift:15` -> `.needsFullResync(reason:)`
- Host likely doesn't request resync from itself — but manual force resync should rebuild from committed log

---

## Files

- `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`
- `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`

---

## Reproduction Steps

1. Start a multiplayer game as host
2. Trigger force resync action
3. Observe that state doesn't rebuild

---

## Related

- [BUG-009: Multiplayer Move Delivery After Reconnect](BUG-009-multiplayer-reconnect.md)

---

## Notes

Need to determine intended behavior before fixing.

---

## Root Cause

`MultiplayerSaga.forceResync()` treated the host as “source of truth” and only called `engine.pushFullSyncToPeers()`. It returned early without restarting the local match or replaying the committed command log.

---

## Fix

Host force resync now:

1. Restarts the local game from the current manifest (`GameEffect.startGame`).
2. Replays the host’s committed command log from seq 1 by re-emitting `.readyToApply` events (`MultiplayerEngine.replayCommittedCommandsFromStart()`).
3. Still pushes a full sync snapshot to peers as a best-effort recovery aid.

---

## Coverage

- `Modules/Multiplayer/Tests/MultiplayerCoreTests/MultiplayerEngineTests.swift`
  - `hostReplaysCommittedCommandsFromStart`
