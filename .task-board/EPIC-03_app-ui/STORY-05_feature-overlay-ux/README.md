# Feature Overlay UX

## Description
Feature overlay / debug visualization UX on the GameBoard.

## Scope
- Feature overlays on the board (Active Tile vs Always vs Hidden).
- Menu badge visuals for meeple/hut placement and debug rendering.
- Documentation for anchor sources and coordinate system.
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoardDebugRenderer.swift`, `HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift`.

Out of scope: changing topology rules.

## Acceptance Criteria
- Default “Active Tile” overlay is user-friendly (pictograms), while “Always” remains a true debug mode with full identifiers.
- Anchor/positioning rules are documented with code references.
- All child tasks in this story are completed and app builds/tests pass.
