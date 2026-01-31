# Disable sheet auto-unfold during play

## Description
After leaving setup, keep the bottom sheet at peek during gameplay; do not auto-expand (including on meepleAction).

## Scope
- Sheet presenter: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift` (`SheetPresenter`)
  - Keep only: `.setup` => `.large`, and setup→non-setup => peek fraction
  - Remove phase-driven auto detent changes for `.meepleAction`
- Setup actions: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` (`PlayerSetupContainer`)
  - Remove `onRequestSheetDetent(.medium)` calls from start/continue/shareplay-start flows
- Out of scope: changing available detents; user can still drag sheet manually

## Acceptance Criteria
- When a match starts (phase leaves `.setup`), sheet folds to peek smoothly without extra intermediate detent requests.
- During gameplay, entering `.meepleAction` does NOT automatically expand the sheet.
- Setup phase still uses `.large` detent.
- Manual QA: start game, place tile, enter meepleAction, ensure sheet stays at peek unless user drags it.
