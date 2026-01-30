# Action Log UX

## Description
On-device action log UX + export tooling.

## Scope
- On-device ActionLog UI behavior and export capabilities.
- Primary module: `Modules/ActionLog`.
- App integration (where the log is shown): `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`.

Out of scope: server-side telemetry.

## Acceptance Criteria
- Newest log entries are easy to find (ordering + scroll behavior).
- Logs can be exported in minimal and full (stdout/stderr) forms.
- All child tasks in this story are completed and relevant builds/tests pass.
