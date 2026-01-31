# Start game bottom-sheet stutter

## Description
Starting a game stutters: the setup bottom sheet begins folding, freezes for ~1–2s, then continues. Identify root cause (call stack) and fix so start-of-game sheet transition is smooth.

## Scope
- Affected UX: transition from setup → gameplay (sheet detent changes + game start actions)
- Likely code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift` (`SheetPresenter`) + `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` start callbacks + `HunterGatherers-iOS/App/→EntryPoint/EntryPoint+Bootstrap.swift` game start
- Investigation tools: Instruments (Time Profiler + Core Animation) and lightweight timestamp logging (removed after fix)
- Blocked by TASK-26: investigate after detent automation is simplified

## Acceptance Criteria
- Repro steps documented in bug notes.
- Instruments capture identifies a concrete main-thread stall cause (specific stack) at the stutter point.
- Fix removes the visible pause; sheet folds smoothly when starting a game on a 120Hz device.
- No regressions: SharePlay start + continuing a saved game do not introduce new stutters.
