# Integrate Saved Games into setup flow

## Description
Remove the intrusive auto 'Saved game found' dialog and add a dedicated Saved Games destination inside the initial setup NavigationStack. Root setup screen shows a Saved Games card/button (disabled/hidden when none). Saved Games page lists unfinished local saves (initially: hot-seat) and provides Continue + Discard actions.

## Scope
- UI: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` (remove confirmationDialog + auto prompt logic; add Saved Games entry + Saved Games page)
- Persistence API: `HunterGatherers-iOS/App/→EntryPoint/EntryPoint+Bootstrap.swift` (reuse has/continue/discard; optionally add a lightweight summary loader if needed)
- Out of scope: multiplayer persistence

## Acceptance Criteria
- App does not auto-present a saved-game prompt on entering setup.
- Setup root shows a Saved Games entry; it is disabled/hidden when no saves exist.
- Saved Games destination lists the hot-seat save and offers Continue + Discard.
- Manual QA: create hot-seat save → relaunch → no prompt → open Saved Games → Continue/Discard works.
