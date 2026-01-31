# Move Pass to tile controls

## Description
Remove the Pass button from the meeple-action bottom sheet. Add a PASS badge menu near the active tile during meeple action; menu contains a confirmation action to pass on follower placement.

## Scope
- Add onPass callback to board view: HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift, HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift
- Remove sheet Pass UI and plumbing: HunterGatherers-iOS/App/UI/GameBoard/GameHUDView.swift, HunterGatherers-iOS/App/UI/GameBoard/GameSheetView.swift, HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift

## Acceptance Criteria
- During meeple action, PASS menu appears near the active tile (right-hand side preferred) and triggers the existing pass action.
- Pass button is removed from the bottom sheet.
- Hot-seat and multiplayer pass still function via existing container logic.
