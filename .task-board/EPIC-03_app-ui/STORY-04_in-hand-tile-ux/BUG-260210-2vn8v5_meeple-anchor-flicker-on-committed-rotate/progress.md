## Status
done

## Assigned To
(none)

## Created
2026-02-10T19:44:27Z

## Last Update
2026-02-10T20:48:10Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
(empty)

## Notes
Investigation summary (2026-02-10): likely primary cause is transient mixed UI state during rotate. GameLoopSaga.rotateCommittedTile dispatches updateBoard -> updateTopology -> setMeepleOptions -> setMeepleHighlights sequentially, and Relux dispatcher applies actions one-by-one (sequentialPerform), so GameBoardState briefly publishes new topology with old highlights. MeepleActionMenusOverlay derives badge color from topology.features[featureID].openConnectors and actions from highlights, so a mixed frame can flash open/closed state. Related code: Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift, .packages/darwin-relux/Sources/Relux/Relux/Relux+Dispatcher/Relux+Dispatcher.swift, HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift, HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift.
Secondary risk: MeepleActionMenusOverlay picks one connection per feature by iterating topology.tileFeatures[coord] dictionary and keeping first-seen connection; dictionary iteration order can vary between topology rebuilds. With MenuBadge identity keyed only by featureID, connectionID can hop and move anchors unexpectedly under rapid rotates. Also note local rotate preview writes staged committed rotation twice (base, then target) in GameBoardView.rotateCommitted, increasing visible transition windows.
Implemented fix (2026-02-10): Meeple action menu badges now derive from MeepleHighlights only (not topology.tileFeatures dictionary), with deterministic per-feature primary connection selection (lowest connectionID; meeple wins tie). Added `isOpen` snapshot to AnchorHighlight in game-loop model so badge color is consistent with the same highlight snapshot and does not flash during topology-only intermediate updates.
Validation (2026-02-10): `cd Modules/HunterGatherersCore && swift test` passed (61 game-loop/core tests). Focused app test passed: `xcodebuild test -project TundraClans.xcodeproj -scheme app-ios -testPlan TundraClans -destination "platform=iOS Simulator,name=iPhone 16,OS=18.6" -only-testing:app-ios-tests/MeepleActionMenusOverlayTests 2>&1 | xcbeautify` (2 tests, 0 failures).
Follow-up fix (2026-02-10): removed committed-rotation snap-back in rotateCommitted. The next target now advances from the currently displayed rotation (temporary illegal -> staged -> committed) and updates staged committed rotation once per tap. This prevents rapid sequential legal rotates from bouncing 90->0->90 before authoritative state catches up.
Also changed meeple action menus to use authoritative tile rotation only (removed staged tile override in GameBoardView.meepleActionMenusOverlay), so menu anchors no longer combine old highlights with preview rotation in the interim frame.
Added tests for new rotation-base helper in GameBoardLogicTests (`displayedCommittedRotation` precedence). Re-ran focused app tests and core package tests successfully.
Applied requested SwiftUI identity hardening (2026-02-10): menu overlay subtree now has explicit `.id` tied to tile coordinate + committed tile rotation, and each menu badge id includes featureID + connectionID + rotation. This prevents SwiftUI reusing menu views across rotation snapshots.
Validation after identity change: focused app tests passed (`GameBoardLogicTests` + `MeepleActionMenusOverlayTests`) and `cd Modules/HunterGatherersCore && swift test` passed.
Third-pass fix (2026-02-10): added atomic `GameAction.syncMeeplePhase(board:topology:options:highlights:)` and switched rotateCommittedTile saga to dispatch this single action instead of four sequential actions. This removes intermediate frames where board rotation updates before highlights/colors.
In GameBoardState reducer, syncMeeplePhase updates boardSnapshot + topology + options + highlights together and then rebuilds tiles. Also switched menu tile source from `state.tile(for:)` to `state.boardSnapshot.tile(at:)` so overlay reads immediate authoritative rotation instead of lagging sorted-renderable cache.
.
Validation after atomic-sync change: focused app tests passed (`xcodebuild ... -only-testing:app-ios-tests/GameBoardLogicTests -only-testing:app-ios-tests/MeepleActionMenusOverlayTests`) and `cd Modules/HunterGatherersCore && swift test` passed.
Reviewed on 2026-02-10 after commit audit: fix set merged via ab3579e, 5f9a80f, 5d4edaf; status advanced from to-review to done.
