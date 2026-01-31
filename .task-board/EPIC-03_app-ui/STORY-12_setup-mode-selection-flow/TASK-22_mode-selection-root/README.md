# Mode selection root

## Description
Implement the new initial setup root screen with mode cards + Saved Games entry, using a NavigationStack + navigationDestination routing.

## Scope
- UI: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`
  - Introduce `SetupRoute: Hashable` (e.g. `.hotseat`, `.sharePlay`, `.savedGames`)
  - Add a root `ModeSelectionView` that renders tappable cards
  - Wire `navigationDestination(for: SetupRoute.self)` to route to Hot-seat + SharePlay pages (and Saved Games placeholder hook)
- Container/view separation: all Relux action dispatch stays inside `PlayerSetupContainer` (views receive callbacks + primitive data only)

## Acceptance Criteria
- Setup root screen renders at least: Hot-seat card, SharePlay card, and Saved Games entry.
- Hot-seat card navigates to the Hot-seat setup page.
- SharePlay card navigates to the SharePlay setup page.
- Saved Games entry is disabled/hidden when no unfinished games exist (using existing `EntryPoint.hasSavedHotseatGame()`).
- No Relux `actions { ... }` calls are added inside pure View structs.
