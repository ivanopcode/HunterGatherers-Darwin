# Increase opponent move banner time

## Description
Draft: увеличить время показа уведомления о последнем ходе противника.

BoardView currently shows the last-move summary banner and auto-dismisses it after ~3s (moveSummaryDismissTask). In multiplayer this is often too fast to read, especially while observing an opponent turn.

## Scope
- Banner timing logic: HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift (moveSummaryDismissTask)

Out of scope: changing the banner text content/layout (only duration).

## Acceptance Criteria
- When the last move is by a non-viewer player (opponent), the move summary banner remains visible for the new agreed duration (e.g. 5s).
- When the last move is by the viewer/local active player, existing behavior is preserved (unless explicitly changed).
- Banner auto-dismiss still cancels/restarts correctly on successive moves and remains suppressed during hotseat restore (state.isHotseatRestoreInProgress).
