# BUG-008: Hut Placement Shows Segment-Only Indicators

| Field | Value |
|-------|-------|
| **ID** | BUG-008 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-river-topology` (`fix/river-topology`) |
| **Created** | 2026-01-30 |

---

## Summary

When placing a hut on a river system, feature indicators only appear on the segment from lake to lake, not the entire river system.

---

## Current Behavior

Feature indicators (piktogrammy/badges) only show on the immediate river segment, not all connected segments in the river system.

---

## Expected Behavior

Hut scores the entire river system. Indicators should highlight all segments that share the same `systemID`.

---

## Open Question

Is this a topology bug (systemID not properly unified) or just a visual display issue?

---

## Technical Context

- Huts score entire river system via shared `systemID`
- FeatureID is per-segment (for meeple blocking rules)
- Visual anchors may be reading `FeatureID` instead of `systemID` for indicator placement

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Topology/TopologyManager.swift`
- `Modules/HunterGatherersCore/Sources/.../Models/Feature.swift` (line 19: `systemID`)
- `HunterGatherers-iOS/App/UI/GameBoard/` (indicator rendering)

---

## Reproduction Steps

1. Build a river system spanning multiple tiles with lakes connecting segments
2. Place a tile where hut placement is available
3. Observe that feature indicators only show on one segment

---

## Related

- [RESEARCH-001: River System Connectivity](RESEARCH-001-river-system-connectivity.md)
- [BUG-002: Canoe Scoring Incorrect](BUG-002-canoe-scoring-incorrect.md)

---

## Notes

May share root cause with canoe scoring bug — both involve river system connectivity.

### Fix

- Root cause was in `GameLoopSaga.buildMeeplePlacementOptions`: hut targets were deduplicated by `systemID` (and river-segment options were suppressed if a `.riverSystem` feature existed on the tile), so only one hut indicator appeared even when multiple river arms shared the same `systemID`.
- Updated hut targeting to expose **all** eligible river features on the active tile while still enforcing “one hut per system” via `systemHasHut(for:in:)`.
