# Resync & Replay UX

## Description
Resync/replay behavior: suppress side effects and avoid accidental triggers during camera gestures.

## Scope
- Multiplayer resync/replay behavior (manual Force Resync + automatic needsFullResync) and its UX impact.
- Ensure deterministic replay is silent (no haptics/sounds/notifications/toasts/camera follow).
- Primary code: `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`.

Out of scope: transport layer changes unless required to prevent false resync triggers.

## Acceptance Criteria
- Resync can be initiated intentionally and is not triggered by UI gestures.
- During resync/replay, user-facing side effects are suppressed.
- After resync, the match returns to a consistent running state.
- All child tasks in this story are completed and tests/builds pass.
