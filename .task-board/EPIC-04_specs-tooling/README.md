# Specs & Tooling

## Description
Tile specs/data pipeline (Specs/) and project tooling (xcgen/xcodegen) supporting development workflows.

## Scope
Maintain Specs/ tile data (tile_db.json + conversion scripts) and project tooling (xcgen/xcodegen manifests, local package wiring) to keep builds reproducible. Excludes gameplay/UI feature work.

## Acceptance Criteria
- Tile specs remain valid and consistent (95 tiles; start/regular/menhir counts)
- Project generation succeeds (`xcgen TundraClans.xcodeprojless`)
- Changes to Specs include corresponding validation/tests where applicable
