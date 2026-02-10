## Status
done

## Assigned To
agent-board-nav-tests

## Created
2026-02-10T14:03:08Z

## Last Update
2026-02-10T18:19:22Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
(empty)

## Notes
Added pure helpers under HunterGatherers-iOS/App/UI/GameBoard/: GameBoardCameraHUDLogic (defaultZoom + resetTarget) and GameBoardDoubleTapDragZoomLogic (zoomScale for double-tap-drag). Wired GameBoardView reset + initial zoom to use GameBoardCameraHUDLogic and BoardGestureView double-tap-drag to use GameBoardDoubleTapDragZoomLogic. Added Swift Testing regression coverage in HunterGatherers-iOS/Tests/GameBoardCameraHUDLogicTests.swift and HunterGatherers-iOS/Tests/GameBoardDoubleTapDragZoomLogicTests.swift, plus persistence wiring assertions in HunterGatherers-iOS/Tests/GameBoardStateTests.swift.
