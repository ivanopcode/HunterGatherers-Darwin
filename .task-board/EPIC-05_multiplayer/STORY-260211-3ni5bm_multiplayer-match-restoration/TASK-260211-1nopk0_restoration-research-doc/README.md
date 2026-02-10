# Write Multiplayer Restoration Research Doc

## Description
Capture restoration strategy + edge cases for multiplayer (SharePlay-first) and link it from SPEC.md.

## Scope
- Write a dedicated restoration research doc in `Docs/`.
- Update `SPEC.md` to link the new doc.
- Keep the doc grounded in the current implementation (`MultiplayerEngine` persistence hooks + `MultiplayerSaga` restore/replay).

## Acceptance Criteria
- `Docs/9_HunterGatherers_Darwin_Multiplayer_Game_Restoration.md` exists and documents: restoration flows, durability risks, and an edge-case checklist.
- `SPEC.md` includes a link to the doc under Primary Specs.
- The doc proposes an actionable epic/story/task breakdown aligned with the task-board.
