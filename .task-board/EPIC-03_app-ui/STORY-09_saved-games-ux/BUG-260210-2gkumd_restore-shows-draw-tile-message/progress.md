## Status
backlog

## Assigned To
(none)

## Created
2026-02-10T16:42:08Z

## Last Update
2026-02-10T16:49:28Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
- [ ] Reproduce reliably (saved hotseat restore)
- [ ] Identify where placement message is emitted during restore
- [ ] Fix restore sequencing/suppression so state resumes playable
- [ ] Add regression test for restore

## Notes
Repro (draft): start a hotseat game, make at least one move, then terminate the app mid-turn and Continue from Saved Games. On restore, a toast/banner appears: 'Draw a tile before placing.' This reads like an error and suggests restore did not resume into a valid tile-in-hand state.
