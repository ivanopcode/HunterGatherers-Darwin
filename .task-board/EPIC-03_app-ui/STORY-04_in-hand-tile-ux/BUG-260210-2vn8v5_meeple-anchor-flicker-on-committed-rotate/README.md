# Meeple anchor flicker on committed rotate

## Description
When rotating the already-placed tile during meepleAction, if two sequential orientations are both legal and both expose meeple/hut actions, action badges briefly flicker (anchor jump and open/closed color flash) before stabilizing.

## Scope
Affected UI path: HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift committed-tile rotation + meepleActionMenusOverlay.
Affected overlay: HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift badge identity/anchor resolution.
Affected data flow: Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift rotateCommittedTile + HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift reducer updates.
Investigate and fix transient mixed-state rendering between topology/highlights/board during rotate.
Keep game rules unchanged; this is a UI consistency and state sequencing bug.

## Acceptance Criteria
- Repro steps are documented in bug notes and reproducible in hot-seat mode.
- Rotating committed tile across two legal orientations with available actions no longer causes badge color flash or rapid anchor flicker.
- Feature badge open/closed visual state is derived from a topology/highlight pair that belongs to the same rotation snapshot (no mixed old/new frame).
- Menu anchor selection per feature is deterministic during rapid rotate taps (no dictionary-order-driven connection hopping).
- Add regression coverage (unit/hosted) for the chosen fix path; tests fail before and pass after fix.
