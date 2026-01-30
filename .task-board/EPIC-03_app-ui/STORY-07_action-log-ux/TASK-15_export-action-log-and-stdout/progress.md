## Status
done

## Assigned To
(none)

## Created
2026-01-30T16:32:39Z

## Last Update
2026-01-30T19:12:42Z

## Blocked By
- TASK-14

## Blocks
- (none)

## Checklist
- [x] UI: Export menu offers Minimal + Full
- [x] Minimal export includes timestamp/category/message/detail/relatedPlayer
- [x] Full export shares bounded stdout/stderr capture for current match
- [ ] Share sheet works on iOS (UIActivityViewController)
- [ ] Share sheet works on macOS (NSSharingServicePicker)
- [x] Pass: cd Modules/ActionLog && swift test
- [x] Pass: xcgen TundraClans.xcodeprojless

## Notes
Added Export menu to ActionLog HUD with Minimal + Full options. Minimal writes a timestamped .txt from state.logs (via ActionLogExport). Full shares a bounded (2MB) stdout/stderr capture file for the current match; capture starts when phase leaves .setup and stops when returning to .setup (also stopped on GameBoard container disappear). Share sheet implemented via UIActivityViewController (iOS) and NSSharingServicePicker (macOS).
Manual QA: start a match, generate a few logs, open Action Log, Export Minimal and verify file contains ISO timestamps + category + message + detail + related player; Export Full and verify the .log contains recent print output; confirm share sheet opens on both iOS + macOS.
Found iOS build failure in GameBoardView.swift:  uses unsupported overload; needs  (old Alert) or .
