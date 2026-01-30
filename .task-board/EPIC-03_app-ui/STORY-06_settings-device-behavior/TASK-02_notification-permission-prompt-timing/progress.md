## Status
done

## Assigned To
(none)

## Created
2026-01-30T16:32:23Z

## Last Update
2026-01-30T18:21:07Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
(empty)

## Notes
Implemented explicit notification-permission UX: removed auth prompt on SharePlay connect; now the Turn notifications toggle requests authorization only when enabled. Added auth-state awareness + Open Settings action when denied. Verified app builds: xcgen + xcodebuild build; ran xcodebuild test (app-ios, testPlan TundraClans). Manual QA still needed per task.
