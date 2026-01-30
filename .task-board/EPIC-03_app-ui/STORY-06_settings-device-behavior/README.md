# Settings & Device Behavior

## Description
Settings affecting system behavior: notifications permission timing, keep-screen-awake, etc.

## Scope
- In-game settings that affect system behavior:
  - Turn notification permission timing and scheduling
  - Keep screen awake / idle timer handling
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`, `HunterGatherers-iOS/App/UI/GameBoard/TurnFeedbackService.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift`.

Out of scope: push notification backend.

## Acceptance Criteria
- Notification permission is requested only at the chosen UX moment.
- Keep-screen-awake toggle works and resets correctly.
- All child tasks in this story are completed and app builds/tests pass.
