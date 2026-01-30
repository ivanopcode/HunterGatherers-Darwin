# Opponent Turn UX

## Description
Multiplayer opponent-turn UX: camera follow, banners, overlays, and timing.

## Scope
- Multiplayer spectator experience while it is not the local player’s turn:
  - Opponent follow camera (auto-zoom in/out)
  - On-board overlays and banners (move summary, “opponent thinking”)
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`

Out of scope: resync/replay suppression (separate story).

## Acceptance Criteria
- Opponent-follow camera behavior matches the agreed UX (timing + magnitude).
- Opponent turn is readable (appropriate banner durations, thinking indicator).
- No unnecessary debug/feature overlays are shown to non-active players.
- All child tasks in this story are completed and relevant app/package tests pass.
