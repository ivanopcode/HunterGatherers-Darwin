## Status
to-dev

## Assigned To
(none)

## Created
2026-02-10T19:44:27Z

## Last Update
2026-02-10T19:45:21Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
(empty)

## Notes
Investigation summary (2026-02-10): likely primary cause is transient mixed UI state during rotate. GameLoopSaga.rotateCommittedTile dispatches updateBoard -> updateTopology -> setMeepleOptions -> setMeepleHighlights sequentially, and Relux dispatcher applies actions one-by-one (sequentialPerform), so GameBoardState briefly publishes new topology with old highlights. MeepleActionMenusOverlay derives badge color from topology.features[featureID].openConnectors and actions from highlights, so a mixed frame can flash open/closed state. Related code: Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift, .packages/darwin-relux/Sources/Relux/Relux/Relux+Dispatcher/Relux+Dispatcher.swift, HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift, HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift.
Secondary risk: MeepleActionMenusOverlay picks one connection per feature by iterating topology.tileFeatures[coord] dictionary and keeping first-seen connection; dictionary iteration order can vary between topology rebuilds. With MenuBadge identity keyed only by featureID, connectionID can hop and move anchors unexpectedly under rapid rotates. Also note local rotate preview writes staged committed rotation twice (base, then target) in GameBoardView.rotateCommitted, increasing visible transition windows.
