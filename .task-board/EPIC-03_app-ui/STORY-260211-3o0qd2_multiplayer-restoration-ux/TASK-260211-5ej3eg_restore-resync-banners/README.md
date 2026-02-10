# Add Multiplayer Restore/Resync Banners

## Description
Add clear UI banners/overlays for multiplayer restoring/resyncing/paused states, driven by MultiplayerSnapshot.matchState and connection state.

## Scope
- Render a clear pause/restore banner in the game board UI while multiplayer is paused (host disconnected, player disconnected, network unstable) or resyncing/restoring.
- Primary code: `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`, `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`.
- Ensure the banner is purely presentational; all gating remains enforced by the container (no direct Relux dispatch in views).

## Acceptance Criteria
- When `MultiplayerSnapshot.matchState` is `.paused(...)`, the game board shows an appropriate banner message and disables interactive controls.
- When paused reason is `.resyncing` (and/or disk restore), the UI indicates “Syncing…” or similar and hides transient move feedback.
- Banner disappears when the match returns to running.
- Add a lightweight automated check or a deterministic manual QA script for each pause reason.
