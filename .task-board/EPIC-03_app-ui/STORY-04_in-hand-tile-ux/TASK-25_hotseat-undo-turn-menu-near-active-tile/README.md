# Hot-seat undo menu near active tile

## Description
Move the hot-seat 'Undo Turn' control from the bottom sheet into an on-board Menu anchored near the active tile. The anchor edge is chosen to keep the button outside the tile and not overlapping neighboring tiles.

## Scope
- UI: `HunterGatherers-iOS/App/UI/GameBoard/GameHUDView.swift`
  - Remove the bottom-sheet Undo button/section for hot-seat mode
- Board overlay: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
  - Add an on-board `Menu` near the active tile during `.meepleAction` only
  - Edge selection: prefer an edge with no adjacent tile; if all edges have adjacent tiles, use bottom edge
  - Style: match meeple placement menus (SwiftUI `Menu`)
- Constraints: must NOT appear in multiplayer and must respect `isInputEnabled` / camera animation

## Acceptance Criteria
- In hot-seat mode and phase `.meepleAction`, an Undo Turn menu appears near the active tile.
- Menu anchor selection prioritizes unconnected edges; if all edges are connected, menu appears at the tile bottom edge.
- Undo Turn action triggers the existing hot-seat undo behavior and returns to start-of-turn.
- Undo is no longer present in the bottom sheet HUD.
- Manual QA: verify placement with free edge vs surrounded tile; menu stays close but outside the tile.
