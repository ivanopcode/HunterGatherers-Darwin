# Move notification permission prompt

## Description
Draft: придумать в какой момент спрашивать пермишен на уведомления.

Current behavior: the app may request notification authorization as soon as a multiplayer session becomes active or when the toggle is enabled (`TurnFeedbackService` is called from `GameBoard+Container`). This can be surprising because the user has not yet seen the value/need for the permission.

Goal: pick an explicit UX moment (with copy) and implement it so the system prompt is shown only when it makes sense.

## Scope
- Permission logic: `HunterGatherers-iOS/App/UI/GameBoard/TurnFeedbackService.swift`
- Trigger points: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`
- Settings UI where the user opts in/out: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`

Out of scope: push notification server infrastructure (this task is local turn notifications only).

## Acceptance Criteria
- Define the chosen prompt moment in code (and short in-app explanation copy), e.g. when the user enables “Turn notifications” (recommended) or another agreed moment.
- The iOS system permission prompt is not shown automatically on SharePlay connect/session start; it is only triggered at the chosen moment.
- If notification authorization is already determined (authorized/denied), no repeated prompting occurs; the UI reflects the state and lets the user manage permissions in system settings.
- Manual QA: join a SharePlay session → verify no prompt; enable the toggle → prompt appears once; disable/enable again → no duplicate prompt; notifications still schedule when backgrounded (`TurnFeedbackService.signalLocalTurnStart`).
