# BUG-002: Canoe (Logboat) Scoring Incorrect

| Field | Value |
|-------|-------|
| **ID** | BUG-002 |
| **Type** | Bug |
| **Priority** | Critical |
| **Status** | Complete |
| **Worktree** | `HG-river-topology` (`fix/river-topology`) |
| **Created** | 2026-01-30 |

---

## Summary

Canoe bonus does not count all lakes in the river system.

---

## Current Behavior

Fewer points awarded than expected. Some lakes in the river system are not counted.

---

## Expected Behavior

Score = 2 x (total lakes in river system, including the lake where canoe tile is placed).

---

## Technical Context

- Scoring formula: `MenhirActionResolver.swift:6-8` -> `2 * lakeCount`
- Lake counting depends on `systemID` connectivity
- **Possible root cause:** River segments may not be properly unified into the same `systemID` when lakes connect them
- `TopologyManager.swift:92-98` handles `unifySystemIDs()` — verify this is called for all lake configurations

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/MenhirActionResolver.swift`
- `Modules/HunterGatherersCore/Sources/.../Topology/TopologyManager.swift`

---

## Reproduction Steps

1. Build a river system that spans multiple tiles with lakes
2. Place a canoe (logboat) menhir tile connected to this system
3. Compare actual score awarded vs manual count of lakes

---

## Related

- [RESEARCH-001: River System Connectivity](RESEARCH-001-river-system-connectivity.md)
- [BUG-008: Hut Placement Shows Segment-Only Indicators](BUG-008-hut-placement-indicators.md)

---

## Notes

### Fix

- Root cause was in `GameLoopSaga.resolveImmediateActions` for `.logboat`: it summed `lakeCount` only from river features on the placed tile, which (a) missed lakes elsewhere in the same `systemID` and (b) could double-count multi-arm lake tiles.
- Updated to compute the **unique** lake count by collecting `terminatingLakes` across **all** river features in the same `systemID`, then scoring `2 * lakeCount`.
