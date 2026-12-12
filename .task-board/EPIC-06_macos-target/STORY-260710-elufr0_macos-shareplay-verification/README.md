# macOS SharePlay / FaceTime Multiplayer Verification

Target: **near release / next session.**

## Description
Verify and enable SharePlay (GroupActivities) multiplayer on macOS. The transport code is
macOS-ready (GroupActivities is cross-platform, Multiplayer module is .macOS(.v12), no iOS-only
guards in the SharePlay path). BUT the current Debug build cannot run SharePlay: its local
entitlements intentionally omit `com.apple.developer.group-session` (dropped so the app can
sign-to-run-locally without registering this Mac). Result at runtime: `isEligibleForGroupSession`
is false and `prepareForActivation()` returns `.activationDisabled` ("SharePlay isn't available yet").

## Steps
- Register this Mac in the Waio team (developer.apple.com → Devices).
- Enable the **Group Activities** capability on App ID `do.waio.hg.app-macos`.
- Build with the FULL entitlements (`group-session` + `application-groups`) + proper signing —
  either add a dedicated dev scheme with full entitlements, or test Release. Keep the
  sign-to-run-locally Debug config intact for day-to-day local runs.
- Fix the retention bug in `MacSharePickerPresenter` (NSSharingServicePicker) — the picker can be
  deallocated before it presents (flagged in the 2026-07 audit).
- Live-test with two devices + two Apple IDs in a FaceTime call: join a session Mac↔Mac and
  Mac↔iOS; exchange moves; verify host/join, resync, and match-end.

## Acceptance Criteria
- A signed macOS build with `group-session` can start/join a SharePlay session from a FaceTime call.
- Moves sync Mac↔Mac and Mac↔iOS; resync + match-end behave.
- The macOS share/invite flow presents without the picker being deallocated early.

## References
- `Modules/Multiplayer/Sources/SharePlay/SharePlayTransport.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift` (`startSharePlay`)
- `HunterGatherers-iOS/App/UI/Sharing/ShareSheetPresenter.swift` (`MacSharePickerPresenter`)
- `HunterGatherers-iOS/App/Configs/HunterGatherers-macOS-Local.entitlements` (Debug — no group-session)
