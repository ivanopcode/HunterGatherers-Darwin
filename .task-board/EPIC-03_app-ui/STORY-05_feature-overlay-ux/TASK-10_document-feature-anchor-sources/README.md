# Document feature anchor sources

## Description
Draft: позиционирование feature пиктограмм во время хода — изучить по коду что является источником координаты (спека карточки?) и записать явно в документацию.

We use two anchor systems depending on the overlay:
- Meeple/hut selection (interactive): prefers tile JSON visual anchors.
- Debug feature badges: intentionally use fallback anchors derived from connection slots to reveal logic/asset mismatches.

Goal: document the exact source-of-truth and include code pointers so future UI changes don’t accidentally swap these behaviors.

## Scope
- Update documentation (choose one):
  - `PROJECT_GUIDE.md` (Debugging & Visualization) and/or
  - `Docs/4_HunterGatherers_Darwin_UI-UX_Interaction_And_Rendering_Specification.md`
- Include code references:
  - `HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift` (uses `tile.definition.visualAnchors?.features` with fallback)
  - `HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift` (`fallbackVisualAnchor`, anchor rotation)
  - `HunterGatherers-iOS/App/UI/GameBoard/GameBoardDebugRenderer.swift` (debug badge rendering)

Out of scope: changing any anchor behavior in code.

## Acceptance Criteria
- Documentation explicitly states which overlays use JSON `visual_anchors` vs fallback anchors, and why.
- Documentation clarifies coordinate space (0–1 normalized, rotated with tile rotation) and how the final screen position is computed.
- Documentation includes direct file references to the current implementations so developers can verify behavior quickly.
