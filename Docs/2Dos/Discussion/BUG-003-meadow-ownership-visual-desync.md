# BUG-003: Meadow Ownership Visual Desync

| Field | Value |
|-------|-------|
| **ID** | BUG-003 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-grassland-sync` (`fix/grassland-sync`) |
| **Created** | 2026-01-30 |

---

## Summary

After placing a meeple on a grassland, not all connected segments visually show ownership until resync.

---

## Current Behavior

Meeple placed on grassland but some visually connected meadow segments don't appear claimed. Resync fixes the display.

---

## Expected Behavior

All grassland segments in the unified feature should immediately show the same ownership.

---

## Technical Context

- Grassland features use Union-Find in `TopologyManager` for connectivity
- Visual rendering reads from topology state
- **Possible cause:** UI layer caches feature data and doesn't refresh after topology unification
- Scoring uses lying tribesmen: `FeatureScorer.swift:45-59`

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Topology/TopologyManager.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/` (visual rendering)

---

## Reproduction Steps

1. Place a meeple on a grassland feature
2. Observe that not all connected meadow segments show ownership
3. Trigger a resync — ownership display corrects itself

---

## Related

- [RESEARCH-002: Grassland Visual Sync](RESEARCH-002-grassland-visual-sync.md)

---

## Notes

Visual-only bug — scoring may still be correct. Needs verification.

---

## Root Cause

Grassland “ownership” visuals are rendered from `TopologySnapshot` occupants inside the main board `Canvas`.
Topology-only updates (meeple/hut placement, scoring cleanup) were not reliably invalidating the `Canvas`,
so some tiles continued to display stale ownership state until a full resync rebuilt the UI.

## Fix

- Add `topologyRevision` to `GameBoardState` and increment it on every `GameAction.updateTopology`.
- Bind `topologyRevision` to the board `Canvas` via `.id(...)` to force a redraw on topology updates.
