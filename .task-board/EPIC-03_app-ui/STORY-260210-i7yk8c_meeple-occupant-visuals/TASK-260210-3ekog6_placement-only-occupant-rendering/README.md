# Render occupants only on placement tile

## Description
Change board occupant rendering to show meeples/huts only on their placement tile; keep legacy feature-wide replication behind a debug toggle.

## Scope
HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift occupant Canvas drawing + GameBoardPreferencesStore/DebugPanel wiring. Add a debug-only preference to enable legacy feature-wide replication.

## Acceptance Criteria
- By default, an occupant is drawn only when occupant.placement.coordinate matches the current tile coordinate (no fallback that draws occupants on other member tiles).
- When multiple occupants exist on one feature, each is drawn only at its own placement coordinate (no duplication across connected tiles).
- A debug menu toggle exists to enable the legacy feature-wide occupant replication for topology debugging.
- Default for the new toggle is OFF; existing users do not see replicated occupants unless they opt in.
- If an occupant lacks placement data (unexpected/legacy), render it at a single deterministic fallback (e.g., one tile) but never replicate it across the whole feature.
