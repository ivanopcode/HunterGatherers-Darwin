# Fit placed tile + controls

## Description
When auto-zooming/focusing on a tile (placement → staged placement → meeple action), include tile-controls footprint (confirm/rotate bar, pass badge, undo badge) in the camera target so controls never end up off-screen or under the peek sheet.

## Scope
- Camera + zoom logic: HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift (zoomToPlacedTile/focus, offsetEnsuringTileVisible)
- Control placement metrics: HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift (tileControlsEdge + clamping helpers)
- Integration with staged placement and meeple-action overlays

## Acceptance Criteria
- Auto-zoom to a newly staged placement keeps the tile and its confirm/rotate controls fully visible above the peek sheet.
- Auto-focus/zoom for meeple action keeps the active tile and PASS/Undo controls fully visible (with clamping), assuming the sheet is at peek.
- No additional camera jitter or late correction animation.
- Manual QA: place tiles near bottom/right edges of viewport; controls remain reachable and on-screen.
