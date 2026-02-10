## Status
closed

## Assigned To
(none)

## Created
2026-01-30T20:58:42Z

## Last Update
2026-02-10T13:02:45Z

## Blocked By
- TASK-04

## Blocks
- (none)

## Checklist
(empty)

## Notes
Intake classification (2026-02-09): implementation-ready.
Obsolete after UI changes: we no longer programmatically expand the bottom sheet on entering .meepleAction (SheetPresenter only adjusts detent for setup), and meeple actions/rotation/confirm are handled by on-tile overlays (GameBoardView.MeepleActionTileControlsOverlay / MeepleActionMenusOverlay). Also, SheetDetent.meepleActionFraction is only defined in gameDetents and never requested via onRequestSheetDetent.
