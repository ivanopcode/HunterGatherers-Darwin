# Sequence meeple sheet after auto-zoom

## Description
(Primary fix) Delay meeple-action bottom-sheet detent animation until the board auto-zoom camera tween completes to avoid main-thread animation contention and visible stutter during zoom-in.

## Scope
- Bottom sheet detent animation: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift` (`SheetPresenter`)
- Board auto-zoom / camera animation: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`BoardView`)
- Container coordination: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift` (pass camera-animating flag into `SheetPresenter` without storing it in `GameBoardState`)

Implementation sketch:
1) Add a local `@State` in `UI.GameBoard.Container` to track `isBoardCameraAnimating`.
2) Add a callback from `BoardView` to the container (fires only when `isCameraAnimating` toggles).
3) In `SheetPresenter`, when phase enters `.meepleAction` and `state.autoZoomEnabled == true`, defer `setSheetDetent(.fraction(meepleActionFraction))` until `isBoardCameraAnimating` has gone true→false (with a short timeout fallback).
4) Remove `withAnimation` around `state.focusCoordinate` assignment (camera tween is already custom-driven) to avoid stacking an extra SwiftUI animation.

## Acceptance Criteria
- On iPhone ProMotion device, when phase transitions into `.meepleAction`, the board zoom-in remains smooth with no visible pause at the moment the bottom sheet begins expanding.
- The meeple-action sheet detent expansion starts only after the camera tween completes (or after a timeout if no camera tween is needed).
- The focused tile remains fully visible after the sheet finishes expanding (no late “correction” camera movement).
- With auto-zoom disabled, the sheet detent expands immediately (no artificial delay) and gameplay is unchanged.
- No regressions in other detent transitions (setup → large, normal → peek, leaving meepleAction → peek).
- Manual QA: record slow-motion/frame-by-frame showing zoom completes before sheet motion begins.
