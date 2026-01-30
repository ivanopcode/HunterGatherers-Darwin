# Hide feature overlays during opponent turns

## Description
Draft: на устройстве оппонента идентификатор feature показывается включая озеро; во время хода противника не показываем его feature пиктограммы.

Current: in Active Tile overlay mode, non-active players can still see debug feature badges on the active tile (rendered by Canvas), including lake feature IDs. Active players see SwiftUI menus instead, which hides non-actionable features; this creates inconsistent visuals across devices and adds noise during opponent turns.

Goal: during multiplayer opponent turns, do not render active-tile feature overlays intended for the active player; keep “Always” overlay mode as the explicit debug option.

## Scope
- Overlay gating: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (boardCanvas `featureOverlayMode` switch)
- Active-tile menus: `HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift`
- Debug renderer: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardDebugRenderer.swift` / `GameBoardLogic.debugDrawInstructions`

Out of scope: changing which actions are valid for lakes/rivers (rules).

## Acceptance Criteria
- In multiplayer, when `isInputEnabled == false` (not the local player’s turn), no feature ID/pictogram overlay is rendered on the opponent’s active tile in Active Tile mode.
- On the active player device (`isInputEnabled == true`), the feature action menus still appear as expected during meeple action.
- “Always” overlay mode continues to render full debug badges on all tiles for debugging.
- Manual QA: start a 2-player SharePlay match, reach meeple-action on opponent turn → observe no feature badges on the board until it becomes the local turn.
