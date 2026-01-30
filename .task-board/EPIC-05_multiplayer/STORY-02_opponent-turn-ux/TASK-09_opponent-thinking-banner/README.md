# Add opponent thinking banner

## Description
Draft: во время хода оппонента — когда поставлена карточка но еще не выбрано действие, добавляем статичное уведомление о том что оппонент дальше думает над ходом.

Goal: when observing an opponent turn in multiplayer, show a non-dismissable banner indicating they are still deciding their follow-up action (meeple/hut/pass). Remove it once the opponent completes the turn.

## Scope
- Banner UI: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (top banner stack)
- Condition should be derived from existing game-loop state visible in UI (e.g. `!isInputEnabled` + `phase == .meepleAction` + actions available).

Out of scope: notifications/push; this is an in-app UI banner only.

## Acceptance Criteria
- In multiplayer, when it is not the local turn (`isInputEnabled == false`) and the opponent is in the follow-up decision phase, a persistent banner is shown (e.g. “Opponent is thinking…”).
- The banner disappears when the opponent completes the turn (phase advances out of meeple action/scoring/end-turn into the next turn).
- The banner does not appear during connectivity pauses (host disconnected/resyncing) — those states keep using the existing multiplayer pause overlay.
- Manual QA: watch opponent place a tile → banner appears while they decide → banner disappears after they finish.
