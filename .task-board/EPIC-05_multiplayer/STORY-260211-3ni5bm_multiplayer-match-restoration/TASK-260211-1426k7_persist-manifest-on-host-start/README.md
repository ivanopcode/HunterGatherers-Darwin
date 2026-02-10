# Persist Manifest On Host Match Start

## Description
Ensure the match host persists the manifest (and empty log) immediately when starting a match, so restoration works even before the first move.

## Scope
- Multiplayer host path: ensure `MultiplayerEngine.becomeHost(manifest:)` persists `SessionManifest` + empty committed log immediately.
- Primary code: `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`, `HunterGatherers-iOS/App/Persistence/MultiplayerMatchStore.swift`.
- Add a minimal automated check in `Modules/Multiplayer/Tests` (in-memory store) or app tests if needed.

## Acceptance Criteria
- Starting a match as host results in a persisted `MultiplayerMatchPersistedState` for the new `sessionID` even before the first command is committed.
- Persisted state uses `lastCommittedSeq == 0` and `lastAppliedSeq == 0` at match start.
- Persisted state for a previous session is not incorrectly reused for the new match.
- Add a regression test that asserts host match start triggers persistence and that a fresh engine can load the persisted state.
