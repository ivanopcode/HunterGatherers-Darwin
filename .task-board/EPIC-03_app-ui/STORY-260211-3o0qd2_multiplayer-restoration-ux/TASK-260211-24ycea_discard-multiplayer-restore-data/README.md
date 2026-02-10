# Add Discard Multiplayer Restore Data Control

## Description
Provide a user-facing control to discard stale multiplayer persisted match data (clear local restore record) when a restore cannot succeed.

## Scope
- Add a user-facing control to clear the persisted multiplayer match record when restoration is impossible or the user wants to reset.
- Primary code: setup flow UI (`HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`) and/or in-match HUD (`HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`).
- Wire to a Relux effect/action that calls `MultiplayerMatchStore.clear(...)` safely (avoid clearing the wrong session).

## Acceptance Criteria
- User can discard the persisted multiplayer match record from the UI.
- Discard is scoped to the active/persisted `sessionID` and cannot accidentally delete unrelated saved data.
- After discard, the app returns to a safe lobby/setup state and no longer attempts auto-restore for that session.
