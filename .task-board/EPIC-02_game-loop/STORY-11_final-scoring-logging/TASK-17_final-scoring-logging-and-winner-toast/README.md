# Final scoring logs + winner notification

## Description
Draft: не понимаю начисляются ли очки за речные системы после последней карты; не вижу информации в глобальном логе. Оранжевый баннер сверху убрать. После финального подсчета вывести уведомление кто выиграл.

Current:
- `startFinalScoring` emits score events but does not write human-readable entries into the ActionLog (`state.logs`).
- `BoardView` shows an orange “Final scoring in progress” banner at the top.

Goal:
- Make final scoring transparent in the in-app log (including river system scoring).
- Remove the noisy top orange banner.
- Present a clear winner (or tie) notification once final scoring is complete.

## Scope
- Final scoring flow: `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift` (`startFinalScoring`)
- Log display: `Modules/ActionLog` + `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (log overlay)
- Remove banner: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift` (`finalScoringBanner`)
- Winner notification UI (new banner/toast) likely in `GameBoardView` top banners.

Out of scope: changing the final scoring rules unless a scoring bug is confirmed.

## Acceptance Criteria
- When final scoring runs, ActionLog receives readable entries for each final-scoring outcome (including river systems), so a player can confirm that points were awarded.
- The orange “Final scoring in progress” banner is removed from the board view.
- After final scoring completes, a winner banner/toast is shown that identifies the winner (or tie) based on final player scores.
- Manual QA: finish a game → verify final scoring entries appear in ActionLog → winner toast appears → no top orange banner.
- `cd Modules/HunterGatherersCore && swift test` passes and app builds with `xcgen TundraClans.xcodeprojless`.
