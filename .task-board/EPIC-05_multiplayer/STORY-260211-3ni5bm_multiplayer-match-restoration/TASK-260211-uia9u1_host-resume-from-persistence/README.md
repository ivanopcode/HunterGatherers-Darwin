# Resume Host From Persisted Match

## Description
Add a host-side restore path so the original match host can reclaim authority after app restart and broadcast a full sync snapshot from the persisted manifest+log.

## Scope
- Extend persistence access so the app/engine can load the latest persisted multiplayer match without already knowing `sessionID`.
- Add a host-only restore API in `MultiplayerEngine` that restores `manifest`, committed log, and sequence counters from persisted state and broadcasts a full sync snapshot.
- Ensure host resume does not rely on `PeerID`-based lobby host election; match authority is `SessionManifest.hostClientID`.
- Primary code: `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`, `Modules/Multiplayer/Sources/Core/MultiplayerMatchPersistence.swift`, `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`.

## Acceptance Criteria
- If a persisted match exists where `manifest.hostClientID == localClientID`, the host can reconnect and resume the match as authority, then broadcast `syncResponse(manifest, committed)` to peers.
- Peers converge to the resumed host and the match unpauses once host heartbeats resume.
- Host resume does not accidentally start a new match session or overwrite state for a different `sessionID`.
- Add automated tests that simulate host crash/restart and validate resumption + full sync broadcast.
