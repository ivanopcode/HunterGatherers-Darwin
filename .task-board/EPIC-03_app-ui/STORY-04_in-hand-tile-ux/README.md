# In-hand Tile UX

## Description
In-hand tile preview + placement gesture UX on GameBoard.

## Scope
- In-hand tile preview presentation, drag-to-place gesture, and related camera adjustments.
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`.

Out of scope: rules/validation (PlacementValidator / core engine).

## Acceptance Criteria
- In-hand tile preview is readable and does not cause accidental interactions during pinch-zoom.
- Turn indication for the in-hand tile is clear without instructional text.
- Camera behavior during placement feels intentional (tile fully visible when appropriate).
- All child tasks in this story are completed and app builds/tests pass.
