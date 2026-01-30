# FEAT-001: Turn Transition Signaling

| Field | Value |
|-------|-------|
| **ID** | FEAT-001 |
| **Type** | Feature |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-turn-feedback` (`feat/turn-feedback`) |
| **Created** | 2026-01-30 |

---

## Summary

Add sensory feedback when turn changes to another player.

---

## Requirements

- Haptic feedback when local player's turn starts
- Optional sound effect on turn change
- Local push notification if app is backgrounded and it becomes user's turn

---

## Technical Context

- Turn advancement: `GameLoopSaga.swift:344` -> `advanceTurn()`, player rotation at lines 351-354
- Notification stub exists: `HunterGatherers-iOS/App Extensions/Notification Service/NotificationService.swift` (empty)
- No haptic/audio framework integration currently

---

## Implementation Notes

### Haptics
- Use `UIImpactFeedbackGenerator` for haptic feedback
- Trigger on `advanceTurn()` when next player is local player

### Audio
- Use `AVAudioPlayer` or system sounds
- Add user preference to enable/disable

### Local Push Notifications
- Use `UNUserNotificationCenter` for local push
- Trigger when `scenePhase != .active` and turn changes to local player
- Request notification permission on first multiplayer game

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../Sagas/GameLoopSaga.swift`
- `HunterGatherers-iOS/App Extensions/Notification Service/NotificationService.swift`
- New: Feedback/haptics service

---

## User Settings

- [ ] Enable haptic feedback (default: on)
- [ ] Enable sound effects (default: on)
- [ ] Enable background notifications (default: on for multiplayer)

---

## Related

- [FEAT-002: Last Move Summary Notification](FEAT-002-last-move-summary.md)

---

## Notes

Important for multiplayer experience — players need to know when it's their turn.
