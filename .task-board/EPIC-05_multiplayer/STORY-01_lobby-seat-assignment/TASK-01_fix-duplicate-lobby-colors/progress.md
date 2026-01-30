## Status
done

## Assigned To
(none)

## Created
2026-01-30T16:32:21Z

## Last Update
2026-01-30T18:50:02Z

## Blocked By
- (none)

## Blocks
- (none)

## Checklist
(empty)

## Notes
Fix: prevent client from re-applying local preferredColor when host snapshot clears it due to conflict; keep optimistic color only if not taken. Added regression test for duplicate lobby color convergence. Verified: cd Modules/Multiplayer && swift test.
