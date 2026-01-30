# Multiplayer

## Description
SharePlay-first multiplayer stack: Modules/Multiplayer engine + app integration (MultiplayerSaga/UI).

## Scope
Maintain SharePlay-first multiplayer implementation across Modules/Multiplayer (transport + engine) and HunterGatherers-iOS/App/Multiplayer (Relux saga integration) as well as multiplayer-specific UI in HunterGatherers-iOS/App/UI. Excludes pure rules engine changes (HunterGatherersCore).

## Acceptance Criteria
- Multiplayer matches start and remain consistent across peers (seat assignment, turn flow, resync)
- Recovery paths behave correctly (auto/full resync, manual Force Resync) without user-facing side effects during replay
- Multiplayer-related tests pass (`cd Modules/Multiplayer && swift test` and relevant app/package tests)
