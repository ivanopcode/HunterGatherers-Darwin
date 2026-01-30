# Fix duplicate lobby colors

## Description
Draft: мультиплеер стартует с двумя одинаковыми цветами игроков.

Observed: when multiple devices join a SharePlay lobby with the same persisted preferred color, the host correctly clears the conflicting seat to `nil`, but the client can re-apply its previous local preferred color when processing the authoritative lobby snapshot. This makes the lobby UI appear to have duplicate colors and can confuse readiness gating.

## Scope
- Multiplayer lobby snapshot merge logic: `Modules/Multiplayer/Sources/Core/MultiplayerEngine.swift` (`handleLobbySnapshot` + color conflict rules)
- Lobby UI consistency: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`
- Persisted preference interaction (if needed): `HunterGatherers-iOS/App/Multiplayer/LobbyIdentityStore.swift`

Out of scope: in-match player colors (manifest seat assignment) once the match has started.

## Acceptance Criteria
- If the lobby host rejects/clears a preferred color due to a conflict, the affected client reflects `preferredColor == nil` (no “local override” back to the conflicted color).
- With two devices that both start with the same saved preferred color, the lobby converges so at most one player keeps that color; the other must pick a different one before the match can start.
- Add a regression test in `Modules/Multiplayer/Tests/MultiplayerCoreTests/MultiplayerEngineTests.swift` covering: (1) two clients request the same color, (2) host snapshot resolves conflict, (3) client snapshot handling does not reintroduce duplicate colors.
- `cd Modules/Multiplayer && swift test` passes.
