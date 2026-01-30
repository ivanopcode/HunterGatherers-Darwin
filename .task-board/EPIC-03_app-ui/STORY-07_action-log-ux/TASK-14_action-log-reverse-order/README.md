# Show newest logs first

## Description
Draft: передать меню логирования так что бы последние действия были наверху.

Current: `ActionLogView` renders logs in insertion order and scrolls to the last entry. Goal: invert the presentation so the newest log entry appears at the top of the list (with sane auto-scroll behavior).

## Scope
- Log UI component: `Modules/ActionLog/Sources/ActionLog/UI/ActionLogView.swift`
- Any call sites relying on the current scroll-to-bottom behavior.

Out of scope: log generation (GameAction.log) and log filtering/export (separate task).

## Acceptance Criteria
- `ActionLogView` displays logs with newest entries at the top.
- When a new log entry is appended, the view keeps the newest entry visible without jarring scroll jumps.
- No regressions in tap-to-expand detail behavior.
- `cd Modules/ActionLog && swift test` passes (and app builds).
