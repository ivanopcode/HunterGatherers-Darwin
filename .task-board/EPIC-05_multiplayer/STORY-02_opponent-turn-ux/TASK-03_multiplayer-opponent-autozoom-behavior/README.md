# Fix multiplayer opponent auto-zoom

## Description
Draft: поведение автозума в мультиплеере.

Current: `BoardView` follows an opponent placement by zooming in to the placed tile and then automatically zooming out after a fixed delay (`cameraAnimationDuration + opponentFollowPauseDuration`). This often feels like “zoom-in then immediate zoom-out” and can happen before the opponent has finished their full turn.

Target behavior:
- When an opponent places a tile, zoom-in occurs but with ~50% of the zoom delta used for the local player’s placement.
- Zoom-out (restore previous camera) happens only after the opponent has fully completed their turn (tile placement + optional meeple/hut + scoring/end-turn), not on a fixed timer.

## Scope
- Camera follow implementation: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`maybeFollowOpponentMove`, `followOpponentPlacement`, `restoreOpponentFollowIfNeeded`, camera animation helpers)
- Turn-phase signals used to decide when the opponent turn is “complete” (likely `GamePhase` transitions visible via `GameBoardState.phase`).
- Add/adjust unit tests around camera return logic if feasible: `HunterGatherers-iOS/Tests/GameBoardCameraReturnLogicTests.swift`.

## Acceptance Criteria
- Opponent follow zoom-in uses a target zoom that is approximately halfway between the current zoom and the local-placement auto-zoom target (clamped to min/max).
- While the opponent is still in the same turn (e.g. `phase == .meepleAction` / scoring), the camera does not auto-restore to the pre-follow camera.
- The camera restores to the pre-follow state when the opponent turn completes (phase advances to the next-turn phases), and it still cancels cleanly if inputs become enabled or auto-zoom is disabled.
- Manual QA: in a 2-player SharePlay match, observe an opponent placing a tile → follow zoom-in happens and stays until their turn ends → then restores.
