# Auto-Resume Multiplayer Match On Launch

## Description
Wire app-level restoration: detect a persisted multiplayer match on launch/reconnect, rebuild local game-loop state silently, and resume (or resync) with the host.

## Scope
- Implement app-level restoration orchestration in `MultiplayerSaga`.
- Client: when manifest arrives, start game loop, replay persisted contiguous prefix silently, then let engine resync tail.
- Host: if a persisted match exists for which local client is the `hostClientID`, restore local game loop from persistence and resume host authority (broadcast full sync).
- Ensure stale/incompatible persisted state produces a clear error and resets to lobby/setup.
- Primary code: `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`, `HunterGatherers-iOS/App/Persistence/MultiplayerMatchStore.swift`, `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`.

## Acceptance Criteria
- After app restart mid-match, the app automatically restores the board state from disk (contiguous committed prefix) and then reconciles via sync without duplicate side effects.
- Host restart mid-match resumes authority (heartbeats + sync snapshot) without requiring manual “Start match”.
- If restore fails due to incompatibility (tile DB hash, protocol version) the app shows an explicit error and returns to lobby/setup with persistence cleared.
- Add at least one automated test (or a deterministic harness) that covers the end-to-end saga flow for crash/restart.
