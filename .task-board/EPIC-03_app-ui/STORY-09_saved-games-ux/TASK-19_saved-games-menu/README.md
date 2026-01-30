# Add Saved Games menu

## Description
Draft: непонятное поведение и меню при попытке восстановить игру. не нужно предлагать восстановить игру сразу при входе. отдельное меню куда заходим и видим сохраненные игры.

Current: when a saved hotseat game exists, `PlayerSetupContainer` immediately presents a confirmation dialog on entry. This is intrusive and can be confusing, especially when the user just wants to start a new match.

Goal: remove the automatic prompt and provide a dedicated “Saved Games” entry point that lists available saves (initially: hotseat save) with explicit Continue/Discard actions.

## Scope
- Setup UI: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` (remove auto prompt; add Saved Games section/sheet)
- Persistence API: `HunterGatherers-iOS/App/EntryPoint/EntryPoint+Bootstrap.swift` (has/continue/discard hotseat save)

Out of scope: multiplayer match persistence (this is hotseat/local save UX only).

## Acceptance Criteria
- App does not automatically present a “Saved game found” dialog on entering setup.
- A clear “Saved Games” menu/button exists in the setup UI; it is disabled/hidden when no saves exist.
- The Saved Games UI shows the saved hotseat game (with any available metadata such as timestamp/players if accessible) and offers Continue and Discard actions.
- Manual QA: create a hotseat save → relaunch app → no prompt → open Saved Games → continue/discard works.
