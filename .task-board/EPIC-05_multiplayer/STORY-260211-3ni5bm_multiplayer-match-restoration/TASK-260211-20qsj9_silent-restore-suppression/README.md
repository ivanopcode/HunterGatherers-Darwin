# Make Restore/Resync Replay UX-Silent

## Description
Ensure disk restore and network resync replays are UX-silent (no haptics/sounds/toasts/camera follow) and input-gated using multiplayer pause state.

## Scope
- Ensure both disk restoration and network resync replays suppress user-facing side effects.
- Use multiplayer pause state (`MultiplayerSnapshot.matchState == .paused(reason: .resyncing)` or a dedicated “restoring” pause) as the source of truth.
- Primary code: `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`, `HunterGatherers-iOS/App/UI/GameBoard/TurnFeedbackService.swift`.
- Coordinate with existing `EPIC-05_multiplayer/STORY-03_resync-replay-ux/TASK-18_suppress-side-effects-during-resync` (expand to include disk restore).

## Acceptance Criteria
- While restoration/resync is in progress, the app does not emit turn haptics, turn sounds, local notifications, transient toasts/banners, or camera follow animations.
- Optimistic multiplayer UI state is cleared on entering restore/resync and reconciled only by authoritative commit/reject.
- After restore/resync completes, normal feedback resumes.
- Add a regression test or automated check (where feasible) that asserts suppression is active during restore/resync.
