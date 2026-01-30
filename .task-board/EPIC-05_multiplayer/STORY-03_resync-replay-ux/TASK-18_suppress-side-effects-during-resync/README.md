# Make resync/replay silent

## Description
Draft: форс ресинк происходит при зум-ине и перемещении камеры; так быть не должно. Состояние доски при ресинке статичное. Уведомления/звуки/другие эффекты не должны воспроизводиться.

Context:
- Multiplayer supports full resync (automatic and manual “Force Resync”). Resync rebuilds local match state from the host manifest + committed command log.
- During this replay/rebuild, we should treat the UI like a deterministic restore: no turn haptics/sounds/notifications, no transient toasts/banners, and no camera auto-follow.

Goal: (1) ensure resync is not accidentally triggered by camera gestures, and (2) ensure resync replay is side-effect free from a UX perspective.

## Scope
- Resync triggers + handling: `HunterGatherers-iOS/App/Multiplayer/MultiplayerSaga.swift` (manual forceResync path + automatic needsFullResync)
- UI side effects to suppress:
  - Turn feedback: `HunterGatherers-iOS/App/UI/GameBoard/TurnFeedbackService.swift` + `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`
  - Board toasts/banners + camera follow: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- Use multiplayer snapshot state (`MultiplayerSnapshot.matchState == .paused(reason: .resyncing)`) as the source of truth for suppression.

Out of scope: changing the resync algorithm itself unless it is proven to be incorrect.

## Acceptance Criteria
- While the multiplayer match is in `paused(reason: .resyncing)`, the app does not emit turn haptics, turn sounds, or schedule local notifications.
- During resync replay, board UI does not show transient move-summary banners, placement messages, or opponent-follow auto-zooms.
- Manual “Force Resync” can still be initiated via the HUD control, but cannot be triggered by camera gestures.
- After resync completes and match returns to running, normal feedback resumes.
- Add at least one regression test or automated check (where feasible) that asserts turn feedback is suppressed during resync.
