# Hide in-hand tile on board overlap

## Description
Draft: карточка in-hand должна пропадать как только происходит пересечение с основной игровой доской и появляться как только пересечение пропадает. Пропадать/появляться с анимацией, но не прогрессивно.

Current: the in-hand preview fades out progressively based on zoom (`inHandPreviewOpacity` fades between zoom 1.5–2.0). This can leave the preview semi-transparent but still interactive, allowing accidental tile drags while the user is performing pinch-zoom gestures.

Goal: make visibility binary and driven by overlap with the board content (placed tiles), with a short show/hide animation and immediate hit-testing disable when hidden.

## Scope
- In-hand preview visibility logic: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`inHandPreviewOpacity`, `currentTilePreviewOverlayView`)
- Determine overlap using:
  - in-hand preview frame (via `GeometryReader` / preference key), and
  - board content bounds (e.g. bounding rect of `state.tiles` projected into screen-space using `boardOffset` + `zoom`).

Out of scope: changing tile drag/placement mechanics (separate task).

## Acceptance Criteria
- The in-hand tile preview hides when it would overlap the placed-board content and reappears when no overlap exists.
- Visibility is boolean (fully visible or fully hidden) with a short animation; it is not continuously tied to zoom level.
- When hidden, the preview is immediately non-interactive (no accidental drag starts during pinch zoom).
- Manual QA: pan/zoom the board so tiles move under the bottom-right preview → preview hides; pan back to empty space → preview shows.
