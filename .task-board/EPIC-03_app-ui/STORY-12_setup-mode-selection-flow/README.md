# Setup mode selection flow

## Description
Refactor the initial Game Setup bottom-sheet into a mode-selection flow. The first screen presents mode cards (Hot-seat local, SharePlay multiplayer) and a Saved Games entry point. Selecting a mode pushes a dedicated configuration page. This structure should be extensible for future modes.

## Scope
- Primary UI: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` (NavigationStack-based setup flow)
- Sheet behavior: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift` (`SheetPresenter`) + setup actions that request detents
- Out of scope: core game rules/scoring, multiplayer persistence

## Acceptance Criteria
- Setup root screen shows mode cards for Hot-seat and SharePlay.
- Tapping a mode navigates to a dedicated configuration page for that mode.
- A Saved Games entry point exists in the setup flow (destination UI implemented in STORY-09).
- During gameplay, the bottom sheet does not auto-expand; it stays at peek by default.
- BUG-01 is fixed and start-of-game sheet motion is smooth.
- All child tasks/bugs in this story are completed and app builds/tests pass.
