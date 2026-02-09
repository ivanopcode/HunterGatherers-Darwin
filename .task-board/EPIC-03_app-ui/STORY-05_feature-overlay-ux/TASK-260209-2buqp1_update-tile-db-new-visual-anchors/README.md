# Update tile_db_new visual anchors

## Description
Adjust visual_anchors used by the active-tile meeple/hut menus so anchors avoid drawn animals/menhirs and are clearly inside their intended features (especially on lake/river tiles). Keep YAML sources and Specs/tile_db_new.json in sync.

## Scope
- Update per-tile YAML visual_anchors in Specs/Tiles/*.yaml (source of truth).
- Regenerate Specs/tile_db_new.json via Specs/Tiles/yml2json.py.
- Ensure anchors do not sit on top of drawn animals/menhirs and that water (river/lake) anchors visually sit on water.

## Acceptance Criteria
- For tiles with animals/menhirs, action menu anchors do not overlap the drawn symbols (spot-check a representative set of tiles).
- Grassland/forest anchors are clearly inside their regions (no ambiguous “near the border” placements on spot-check).
- River/lake anchors visually belong to water on spot-check.
- Specs/tile_db_new.json is regenerated and consistent with YAML.
