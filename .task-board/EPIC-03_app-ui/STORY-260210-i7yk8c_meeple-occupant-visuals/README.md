# Meeple occupant visuals

## Description
Refine how placed meeples/huts are rendered on the board so they appear only where they were physically placed (on a specific tile), not duplicated across the entire connected feature. Keep the legacy feature-wide replication as a debug-only opt-in. Also ensure shaman (immediate return) selection mode stays visually unambiguous, and improve the occupant marker styling to be production-quality (not debug-looking).

## Scope
Board rendering layer in HunterGatherers-iOS (Canvas overlays for occupants), debug panel preferences, and shaman selection overlay visuals. No rules/scoring changes.

## Acceptance Criteria
- Default occupant rendering shows each meeple/hut only at its recorded placement (tile coordinate + connection/anchor), not across other connected tiles.
- Grassland/forest/river segment/river system occupancy no longer produces multiple on-board markers for a single placed piece.
- Legacy behavior (replicate occupant markers across the entire feature) remains available as a debug menu opt-in and is OFF by default.
- During shaman immediate-return selection, the board does not show replicated occupant markers for forests/river systems (selection stays unambiguous).
- Occupant marker visuals are updated to look utilitarian but production-ready (consistent typography/colors/materials; not “debug circles with letters”).
