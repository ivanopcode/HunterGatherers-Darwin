# Make Resume vs Start Match Explicit

## Description
Make ‘Resume match’ vs ‘Start new match’ behavior explicit in the SharePlay setup flow when a match is already in progress or a persisted restore record exists.

## Scope
- In the SharePlay setup flow, distinguish:
  - “Start match” (host creates a new `SessionManifest.sessionID`)
  - “Resume match” (match already in progress / persisted restore data exists)
- Ensure the UI never silently starts a new match when an old one is restorable.
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` and multiplayer state selectors.

## Acceptance Criteria
- When a match is already in progress, the primary action is Resume (or Continue) rather than Start New.
- When no match exists, Start Match remains available for the lobby host.
- The flow is unambiguous and prevents accidental match restarts that strand other peers.
- Manual QA: start match, terminate one device, relaunch -> sees Resume state; starting a new match is a deliberate, explicit action.
