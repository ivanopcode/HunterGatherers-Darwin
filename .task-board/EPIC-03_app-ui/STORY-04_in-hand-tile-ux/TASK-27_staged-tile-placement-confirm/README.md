# Staged tile placement + confirm

## Description
After drag-end on a valid coordinate, enter a staged (pre-commit) placement state: render the tile on the board but do not dispatch placement yet. Show per-tile controls near the staged tile: rotate left, confirm (checkmark) in the middle, rotate right. Confirm dispatches placement and transitions to meeple action as before.

## Scope
- Placement gesture + staged UI state: HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift
- Container wiring for draft rotation callback stays unchanged; confirm uses existing onPlaceTile callback

## Acceptance Criteria
- Drag-end on a valid coordinate does NOT immediately commit; it shows a staged tile on the board.
- Staged controls: Rotate Left / Confirm / Rotate Right are visible near the staged tile (prefer below tile; clamped on-screen).
- Rotate updates staged tile rotation visually.
- Confirm commits placement via existing onPlaceTile callback and clears staged state.
- The "Drag the tile onto the board" label is removed from the in-hand UI.
