## Status
done

## Assigned To
agent-saved-games

## Created
2026-01-30T16:32:44Z

## Last Update
2026-01-31T10:08:22Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
- [x] Remove saved-game auto prompt
- [x] Add Saved Games destination + root entry
- [x] List hot-seat save + actions
- [x] Update UI after discard
- [x] Validate build (xcgen + compile)

## Notes
Validation:
- `xcgen TundraClans.xcodeprojless`
- `xcodebuild build -project TundraClans.xcodeproj -scheme app-ios -destination 'platform=iOS Simulator,OS=18.5,name=iPhone 16' -derivedDataPath /tmp/TundraClansDerivedData-task19 2>&1 | xcbeautify --quiet`
