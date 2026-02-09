## Status
analysis

## Assigned To
(none)

## Created
2026-01-30T16:32:25Z

## Last Update
2026-02-09T17:04:38Z

## Blocked By
- TASK-03

## Blocks
- TASK-20
- TASK-21

## Checklist
(empty)

## Notes
New observation: stutter occurs at the exact moment the bottom sheet begins expanding to the meeple-action detent (phase -> .meepleAction). Likely main-thread contention between SwiftUI sheet detent animation/layout and Canvas full-board redraw driven by CADisplayLink camera tween. Proposed fixes: (1) sequence sheet detent expansion after camera tween completes; (2) reduce per-frame board Canvas cost via viewport culling.
Intake classification (2026-02-09): needs profiling/root-cause confirmation before implementation.
