# Restored game shows "Draw a tile before placing"

## Description
After continuing a saved game, the UI shows "Draw a tile before placing." which reads like an error and suggests the restored state is not ready to play. Restored games should resume in a valid turn phase (tile in hand or prompt to draw) without spurious error messaging, allowing the player to continue immediately.

## Scope
- Hotseat restore path: `HunterGatherers-iOS/App/→EntryPoint/EntryPoint+Bootstrap.swift` (`restoreHotseatGame(_:)`) replays `HotseatSave.moves` immediately after `GameEffect.startGame(save.setup)`.
- Error text comes from `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift` (`placeTile(_:)`) when `currentTile == nil`.
- Likely issue: restore replays `.placeTile` (draft) before the game loop has produced a tile-in-hand, or we surface placement messages during restore.
- Related persistence types: `HunterGatherers-iOS/App/Persistence/HotseatGameStore.swift` (`HotseatSave`, `HotseatMove`).

## Acceptance Criteria
- Continuing a saved hotseat game does not display the `"Draw a tile before placing."` message at any point during restore.
- After restore completes, the player can continue immediately (either with the previously in-hand tile restored, or with a clear/intentional prompt to draw) without an error-looking toast.
- Regression coverage: add a hostless or hosted test that restores a `HotseatSave` containing a `.placeTile` draft move and asserts no placement-message is emitted during restore.
