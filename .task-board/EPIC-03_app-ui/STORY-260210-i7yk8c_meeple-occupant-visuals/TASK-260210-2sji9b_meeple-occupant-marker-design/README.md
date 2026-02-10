# Improve occupant marker design

## Description
Refresh the on-board occupant marker (meeple/hut) visuals to be minimalistic but production-quality (not debug-looking).

## Scope
Board occupant marker drawing (Canvas) and any supporting SwiftUI views/assets used for meeple/hut indicators.

## Acceptance Criteria
- Occupant markers look consistent with the app UI (material/background, clear silhouette/icon, subtle shadow/outline) and no longer resemble debug circles with single-letter labels.
- Meeple vs hut are visually distinct at a glance.
- Markers remain readable across zoom levels (clamped scale) and on both light/dark backgrounds.
- No gameplay logic changes; purely visual.
