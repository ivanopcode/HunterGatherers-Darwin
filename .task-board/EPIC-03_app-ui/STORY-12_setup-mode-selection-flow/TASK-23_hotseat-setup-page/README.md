# Hot-seat setup page

## Description
Move the existing local/hot-seat player configuration UI into a dedicated navigation destination page.

## Scope
- UI: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`
  - Extract the existing local player list UI + Start Local Game button into `HotseatSetupView` (pure View)
  - Keep existing child views (player rows, add/remove, start button) reused where possible
- Container: `PlayerSetupContainer` provides callbacks (`onAddPlayer`, `onRemovePlayer`, `onStartGame`, etc.) and passes atomic data to `HotseatSetupView`

## Acceptance Criteria
- Hot-seat setup page shows current local players, allows add/remove/edit (name/color/symbol), and enables Start when rules allow.
- Pressing Start begins a local game via the existing container callback.
- UI no longer shows local player list on the setup root; it appears only on the Hot-seat setup destination.
