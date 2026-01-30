# Replace in-hand label with turn border

## Description
Draft: убрать надпись над карточкой in-hand ("drag tile onto the board") и вместо этого вначале хода окрашивать бордер карточки в цвет активного игрока.

Current: the in-hand tile preview shows a text instruction (“Drag the tile onto the board”) plus a small color dot.

Goal: remove the instruction text and use a clear visual turn indicator directly on the tile preview (border stroke in active player color).

## Scope
- In-hand tile preview UI: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`currentTilePreview` + `previewTile(for:)`)
- Uses existing player tint mapping (`PlayerColor.tint`).

Out of scope: changing the tile drag gesture behavior (handled in a separate task).

## Acceptance Criteria
- The “Drag the tile onto the board” label is removed from the in-hand tile UI.
- The tile preview renders a border stroke in the active player color when a `currentTile` exists.
- The border does not interfere with drag gesture hit-testing and does not introduce layout jitter.
- Manual QA: start a turn → tile preview shows colored border; during opponent turn → border reflects opponent color.
