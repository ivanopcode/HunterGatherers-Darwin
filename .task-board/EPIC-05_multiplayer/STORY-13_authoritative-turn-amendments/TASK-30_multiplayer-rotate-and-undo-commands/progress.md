## Status
done

## Assigned To
(none)

## Created
2026-02-06T20:01:16Z

## Last Update
2026-02-10T20:48:10Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
- [ ] Add `GameCommand.rotateCommittedTile` and `GameCommand.undoCommittedTilePlacement` cases
- [ ] Bump `MultiplayerProtocolVersion.current` and document protocol break
- [ ] Map new commands to effects in `MultiplayerSaga.apply(command)`
- [ ] Add `GameEffect.rotateCommittedTile` and `GameEffect.undoCommittedTilePlacement`
- [ ] Implement rotate handler in `GameLoopSaga` with strict phase/coordinate/legality guards
- [ ] Implement undo handler in `GameLoopSaga` that reverts only current committed placement
- [ ] Recompute topology + meeple options/highlights deterministically after rotate/undo
- [ ] Wire multiplayer UI container actions to submit authoritative rotate/undo commands
- [ ] Keep temporary illegal rotation local-only and block confirm/command submit while illegal
- [ ] Add protocol codec tests for new command payloads
- [ ] Add game-loop tests for valid/invalid rotate and undo scenarios
- [ ] Add replay/resync regression coverage with command logs containing rotate/undo
- [ ] Run `xcgen`, build, and targeted tests before closing task

## Notes
Intake classification (2026-02-09): needs protocol compatibility/release-plan confirmation before implementation.
Reconciled on 2026-02-10 after commit audit: implementation appears landed in 59cfe52 (authoritative turn commit pipeline) and 3883a79 (rotate/undo commands + protocol + tests), but task status remained analysis.
