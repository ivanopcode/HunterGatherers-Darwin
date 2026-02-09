# Add friendly feature menu indicators

## Description
Replace numeric F## badges in active-tile meeple/hut menus with user-friendly role indicators, controlled by a preference (default enabled).

## Scope
- Add a persisted GameBoard preference (default: enabled).
- Expose the preference in the in-game debug panel.
- Update active-tile action menu badges in HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift to render role letters (F/H/G) when enabled.
- Keep existing numeric feature IDs available when the preference is disabled.

## Acceptance Criteria
- New toggle exists (default ON) to control friendly menu indicators.
- When ON, active-tile action menu badges show:
  - H when hut placement is available for that feature.
  - Otherwise F for fisherman (standing meeple on river).
  - Otherwise G for gatherer (standing meeple on forest).
  - Otherwise H for hunter (lying meeple on grassland).
- When OFF, badges show the existing F## label.
- Manual QA: enter meeple action on a tile with multiple feature types; toggle setting; badge labels update immediately.
