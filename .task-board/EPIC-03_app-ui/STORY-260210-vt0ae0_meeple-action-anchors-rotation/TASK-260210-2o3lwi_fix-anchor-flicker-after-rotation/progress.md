## Status
done

## Assigned To
(none)

## Created
2026-02-10T16:45:21Z

## Last Update
2026-02-10T20:48:10Z

## Blocked By
- (none)

## Blocks
- TASK-260210-fgf414

## Checklist
- [ ] Reproduce + capture a short screen recording
- [x] Identify stale state source (VM diffing / view identity / async update)
- [x] Fix: atomic anchor VM update + stable IDs across rotations
- [ ] Add regression test or deterministic QA steps

## Notes
Implemented in worktree HG-meeple-anchor-flicker on branch fix/meeple-anchor-flicker. Fix: reorder rotateCommittedTile action dispatch so updateTopology + setMeepleOptions + setMeepleHighlights publish before updateBoard (which awaits rebuildTiles), preventing 1–2 frame stale anchor state after rotation.
Manual QA: start game → place tile → enter .meepleAction → rotate tile rapidly; verify badge color/state never flashes the previous rotation.
Validation: xcgen TundraClans.xcodeprojless, Modules/HunterGatherersCore swift test, and xcodebuild build (app-ios, iOS Simulator id=0A1EC184-3344-453A-8A5A-4840C37C29C5).
Reviewed on 2026-02-10 after commit audit: implemented across ab3579e, 5f9a80f, and 5d4edaf with matching notes/tests.
