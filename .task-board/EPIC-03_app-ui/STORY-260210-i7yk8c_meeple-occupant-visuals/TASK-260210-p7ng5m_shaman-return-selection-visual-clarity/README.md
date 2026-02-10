# Clarify shaman return selection visuals

## Description
During shaman immediate-return selection, avoid confusing feature-wide occupant markers (especially for forest/river system) and ensure return menus target the true placement location.

## Scope
Shaman selection overlay + board occupant rendering during GamePhase.immediateAction. Primary UI code: HunterGatherers-iOS/App/UI/GameBoard/Subviews/ShamanSelectionMenusOverlay.swift and GameBoardView occupant overlays.

## Acceptance Criteria
- In shaman return selection mode (immediate action), the board does not show feature-wide replicated occupant markers for forests/river systems.
- Return target menus/badges are positioned using the occupant’s recorded placement coordinate/connection whenever available.
- If placement data is missing, do not place misleading markers across a whole forest/river system; prefer hiding that target or using a single deterministic fallback.
- Selection remains tappable and unambiguous when multiple returnable pieces exist.
