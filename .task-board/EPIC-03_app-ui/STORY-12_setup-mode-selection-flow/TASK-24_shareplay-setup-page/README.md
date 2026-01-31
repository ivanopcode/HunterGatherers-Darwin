# SharePlay setup page

## Description
Move the existing SharePlay connect/lobby/match-start UI into a dedicated navigation destination page.

## Scope
- UI: `HunterGatherers-iOS/App/UI/GameBoard/PlayerSetupView.swift`
  - Extract the existing SharePlay sections (connect/invite, lobby list, ready state, start match, leave) into `SharePlaySetupView` (pure View)
  - Keep the existing helper subviews (SharePlaySection, SharePlayLobbySection, SharePlayMatchStartingSection) reused
- Container: `PlayerSetupContainer` passes computed snapshot values + callbacks (`onStartSharePlay`, `onStartSharePlayMatch`, `onLeaveSharePlay`, lobby update callbacks)

## Acceptance Criteria
- SharePlay setup page displays the same lobby/match-start capabilities as today (connect/invite, choose color, ready, host start).
- Setup root does not show SharePlay lobby UI directly; it appears only on the SharePlay setup destination.
- No regressions: connecting to SharePlay and starting a match still works end-to-end.
