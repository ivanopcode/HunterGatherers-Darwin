# Multiplayer Restoration UX

## Description
UX for multiplayer restoration: resume/discard affordances, restore/resync banners, and clear errors for stale/incompatible persisted matches.

## Scope
- UI/UX for multiplayer match restoration and recovery.
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`, `HunterGatherers-iOS/App/UI/GameBoard/TurnFeedbackService.swift`, and setup flow entry points (e.g. `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`).
- Includes: restore/resync banners, resume/discard controls, and explicit error messaging for stale/incompatible saves.
- References: `Docs/9_HunterGatherers_Darwin_Multiplayer_Game_Restoration.md`.

## Acceptance Criteria
- When a multiplayer restore/resync is in progress, the UI clearly indicates the state and disables inputs.
- Users have a deterministic way to discard stale multiplayer restore data.
- Restore failures (tile DB mismatch, protocol mismatch, decode failure) surface a clear error and route back to lobby/setup.
- No accidental match restarts: “Start match” and “Resume match” are unambiguous.
