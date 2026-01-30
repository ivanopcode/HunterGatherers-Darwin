# Fit placed tile when no follow-up actions

## Description
Draft: если у игрока на карточке которую он ставит нет возможных ходов дальнейших действий (установка миплов или хижин) то выравниваем карту так чтобы была видна вся карта на экране.

Context: the game loop can immediately skip the meeple phase when `MeeplePlacementOptions.hasActions == false` (see `GameLoopSaga.prepareMeeplePhase`). In this fast-path, we still auto-zoom on tile placement, but we should ensure the placed tile is fully visible (not clipped by sheet/banners) since there is no follow-up interaction required.

## Scope
- Placement auto-zoom: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`zoomToPlacedTile`, `offsetEnsuringTileVisible`, placement gesture end)
- Signal for “no actions”: derived from `MeeplePlacementOptions.hasActions == false` behavior or observable state transitions (`meepleOptions` cleared and phase advances).

Out of scope: changing the underlying rules that determine meeple/hut availability.

## Acceptance Criteria
- When placing a tile that results in no available meeple/hut/shaman actions, the auto-zoom centers the placed tile such that the full tile is visible on-screen (including edges) without manual panning.
- The camera adjustment does not introduce additional zoom-in/zoom-out jitter or interfere with the normal camera return behavior.
- Manual QA: find a placement with zero follow-up actions → drop tile → verify entire tile is visible above the bottom sheet.
