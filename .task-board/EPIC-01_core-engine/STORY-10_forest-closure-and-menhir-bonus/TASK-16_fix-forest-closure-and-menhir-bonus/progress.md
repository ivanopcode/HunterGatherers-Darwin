## Status
done

## Assigned To
(none)

## Created
2026-01-30T16:32:40Z

## Last Update
2026-01-30T18:27:23Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
- [x] Add regressions for forest closure + menhir bonus
- [x] Fix forest closure false-positive (MEN_FOREST_CATHEDRAL connectors)
- [x] Fix menhir bonus to trigger once per closure
- [x] Validate: swift test + xcgen

## Notes
Root causes:
- Premature forest closure traced to data inconsistency: MEN_FOREST_CATHEDRAL had FOREST edges on all sides but its FOREST connection only listed N+E, so topology openConnectors dropped to 0 after connecting those two edges.
- Menhir bonus could re-trigger because pendingClosedFeatures filtered only by scoredFeatures; a closed menhir-forest with no scoring outcome was never marked handled.
Fixes:
- Updated Specs/tile_db.json (MEN_FOREST_CATHEDRAL connects now N+E+S+W) and made TileDatabaseLoader prefer Specs/tile_db.json (with a defensive normalization for cathedral in case fallback data is used).
- GameLoopSaga now marks closed menhir forests as handled even when unscored, preventing repeated bonus triggers.
Validation:
- cd Modules/HunterGatherersCore && swift test (PASS)
- xcgen TundraClans.xcodeprojless (PASS)
