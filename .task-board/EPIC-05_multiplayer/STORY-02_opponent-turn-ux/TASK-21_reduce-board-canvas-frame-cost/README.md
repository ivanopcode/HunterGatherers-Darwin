# Reduce per-frame Canvas cost during zoom

## Description
(Lower priority) Reduce per-frame work during zoom by culling offscreen tiles and other cheap wins so auto-zoom remains smooth even when the bottom sheet animates. Use as a follow-up if TASK-20 sequencing alone does not fully eliminate stutter or if late-game performance is still marginal.

## Scope
- Add visible-bounds helper in `HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift` (e.g. `visibleCoordinateBounds(...)`) that returns an (x,y) inclusive range given `canvasSize`, `boardOffset`, `zoom`, `tileSize`, and padding tiles.
- Update `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`boardCanvas`) to skip drawing tiles whose `RenderableTile.coordinate` is outside the visible bounds.
- Keep padding of ~2 tiles to avoid edge pop-in during fast pans/zooms.
- Add unit tests in `HunterGatherers-iOS/Tests/GameBoardLogicTests.swift` validating bounds math for zoom changes and board offsets.

## Acceptance Criteria
- With ≥60 placed tiles, auto-zoom does not hitch while the bottom sheet animates.
- Panning/zooming does not show missing tiles at the viewport edges (padding prevents pop-in).
- Visible-bounds helper is unit-tested for zoom in/out and offset shifts.
- Rendering output for the visible region is unchanged (tile positions/rotations/meeple overlays match before the change).
