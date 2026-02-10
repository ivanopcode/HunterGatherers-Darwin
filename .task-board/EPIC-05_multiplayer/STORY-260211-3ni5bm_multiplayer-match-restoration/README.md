# Multiplayer Match Restoration

## Description
Persist + restore in-progress SharePlay matches across app restarts (host + clients), including host authority resume, silent replay, and robust stale/compat handling.

## Scope
- Multiplayer persistence + restoration flows (host + clients) for SharePlay-first matches.
- Primary code: `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift`, `Modules/Multiplayer/Sources/Core/MultiplayerMatchPersistence.swift`, `HunterGatherers-iOS/App/Persistence/MultiplayerMatchStore.swift`, `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`.
- Includes: persistence durability hardening, host resume-from-disk, restore/replay side-effect suppression hooks.
- Excludes (tracked separately in EPIC-03): large UI redesign of setup flow/Saved Games beyond minimal affordances.
- Research reference: `Docs/9_HunterGatherers_Darwin_Multiplayer_Game_Restoration.md`.

## Acceptance Criteria
- After force-quit/crash mid-match, relaunch + rejoin SharePlay session restores the match deterministically on both host and clients.
- Host can reclaim authority from persisted state and broadcast a full sync snapshot; peers converge and unpause once host heartbeats resume.
- Disk restore/replay is silent (no haptics/sounds/toasts/camera follow) while restore is in progress.
- Persisted multiplayer state is rejected/cleared on protocol version mismatch, tile DB hash mismatch, or decode corruption, with a clear error path back to lobby/setup.
- Add automated tests covering: client crash restore, host crash restore, and host commit durability window.
