# Final Scoring Visibility

## Description
Final scoring logging + visibility (river systems, winner announcement).

## Scope
- Final scoring computation + how it is surfaced to the player (logs/banners/winner).
- Game loop driver: `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift`.
- UI surfaces: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` and ActionLog UI.

Out of scope: major rules changes unless a scoring bug is confirmed.

## Acceptance Criteria
- Final scoring is visible and auditable in the in-app log.
- Winner/tie is clearly communicated.
- All child tasks in this story are completed and `cd Modules/HunterGatherersCore && swift test` passes.
