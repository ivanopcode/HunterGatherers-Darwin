## Status
done

## Assigned To
(none)

## Created
2026-01-30T16:32:30Z

## Last Update
2026-01-30T18:21:07Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
(empty)

## Notes
Added keep-screen-awake preference (default true) + in-game settings toggle. Container updates UIApplication.isIdleTimerDisabled while phase != .setup and restores on exit/foreground changes. Verified app builds: xcgen + xcodebuild build; ran xcodebuild test (app-ios, testPlan TundraClans). Manual QA still needed per task.
