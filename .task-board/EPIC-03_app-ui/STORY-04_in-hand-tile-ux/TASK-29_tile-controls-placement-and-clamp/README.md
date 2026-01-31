# Tile controls placement + clamp

## Description
Implement shared placement rules for per-tile controls (Undo, PASS, staged rotate/confirm bar). Controls should prefer the tile's bottom edge when that side is free (no adjacent tile), otherwise choose another free edge; if all edges are occupied, fall back to bottom. Add point clamping so controls never render off-screen and never overlap the peek bottom sheet area.

## Scope
- Control edge selection + clamping helpers: HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift
- Use helpers in overlays: HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift
- Update/replace existing undo-edge tests: HunterGatherers-iOS/Tests/HotseatUndoMenuEdgeTests.swift

## Acceptance Criteria
- New helper chooses an edge with priority: south → east → west → north when that edge has no neighbor; if all edges have neighbors, returns south.
- All tile control overlays use shared helper(s) for both edge selection and point clamping.
- Clamping keeps the full control inside the visible board rect, with a reserved bottom area equal to peek sheet fraction.
- Unit tests cover edge selection priority and the all-edges-occupied fallback.
