# Lobby & Seat Assignment

## Description
Lobby correctness (player colors/seat assignment) before match start.

## Scope
- Multiplayer lobby state and seat assignment rules (pre-match): `Modules/Multiplayer/Sources/Core`
- App/UI integration that presents lobby state and color picking: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`

Out of scope: in-match sync/commands (covered by other stories).

## Acceptance Criteria
- Lobby converges across peers with a single authoritative view (no client-only ghost state).
- Player colors are unique before match start and the UI makes conflicts obvious/resolvable.
- All child tasks in this story are completed and relevant tests pass (`cd Modules/Multiplayer && swift test`).
