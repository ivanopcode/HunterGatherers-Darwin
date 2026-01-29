# BUG-007: Force Resync Not Working for Host

| Field | Value |
|-------|-------|
| **ID** | BUG-007 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Open |
| **Worktree** | `HG-multiplayer-sync` (`fix/multiplayer-sync`) |
| **Created** | 2026-01-30 |

---

## Summary

Force resync functionality doesn't work when triggered by the host player.

---

## Current Behavior

When host triggers force resync, nothing happens.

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
