# Use pictograms for active-tile features

## Description
Draft: заменить дебаг названия feature (F69, F70, …) на более абстрактные пиктограммы.

We currently show feature IDs (F##) in two places:
- SwiftUI action menus on the active tile during meeple action.
- Canvas debug overlay (depending on FeatureOverlayMode).

Goal:
- In the default “Active Tile” mode, show abstract per-feature pictograms (forest/grassland/river/lake) instead of numeric F## identifiers.
- Keep full identifiers available in “Always” mode for debugging.
- Preserve the existing “closed feature” visual identity (currently green fill when openConnectors == 0).

## Scope
- Active tile menu badges: `HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift`
- Canvas debug badges (always-mode): `HunterGatherers-iOS/App/UI/GameBoard/GameBoardDebugRenderer.swift` + `HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift`
- Overlay mode selection persists via preferences: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift` (FeatureOverlayMode)

Out of scope: changing gameplay rules or topology; this is purely presentation.

## Acceptance Criteria
- In FeatureOverlayMode.Active Tile, action menus on the active tile display a distinct pictogram per FeatureType (forest/grassland/river/lake) instead of “F##”.
- Closed/completed features remain visually distinguishable (e.g. green fill) consistent with current debug styling.
- In FeatureOverlayMode.Always, Canvas debug overlay still shows full feature identifiers (F##) on all tiles.
- New visuals have reasonable accessibility labels (so VoiceOver does not read “image” only).
- Manual QA: enter meeple action on a tile with multiple feature types → badges show pictograms; switch overlay mode to Always → full F## badges appear across tiles.
