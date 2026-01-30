# RESEARCH-002: Grassland Visual Sync

| Field | Value |
|-------|-------|
| **ID** | RESEARCH-002 |
| **Type** | Research |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-grassland-sync` (`fix/grassland-sync`) |
| **Created** | 2026-01-30 |

---

## Context

Bug report: After placing a meeple on a grassland, not all connected segments visually show ownership until resync.

Related: [BUG-003: Meadow Ownership Visual Desync](BUG-003-meadow-ownership-visual-desync.md)

---

## Questions to Investigate

1. When does UI layer refresh feature ownership display?
2. Is there a cache that needs invalidation after topology changes?
3. Does Union-Find unification trigger UI refresh?

---

## Background

### Grassland Feature Management

- Grasslands use Union-Find in `TopologyManager` for connectivity
- When tiles are placed, grassland features may unify
- Meeple ownership applies to entire unified feature
- UI needs to reflect ownership across all segments

### Current Flow (Suspected)

```
Tile Placed
    |
    v
TopologyManager unifies grasslands
    |
    v
Meeple placed on feature
    |
    v
UI refreshes (partial?)
    |
    v
Some segments don't update <-- BUG HERE
```

---

## Files to Review

- `Modules/HunterGatherersCore/Sources/.../Topology/TopologyManager.swift`
  - Union-Find implementation
  - Feature unification logic
- `HunterGatherers-iOS/App/UI/GameBoard/`
  - Feature rendering
  - State observation / refresh triggers

---

## Investigation Steps

1. Trace grassland feature creation and unification
2. Identify where UI reads feature ownership
3. Check if UI caches feature data
4. Find where cache invalidation should occur
5. Verify UI refresh triggers after topology changes

---

## Potential Causes

### Theory A: Stale Cache
UI layer caches feature data and doesn't refresh after unification.

### Theory B: Partial State Update
State update doesn't propagate to all relevant UI components.

### Theory C: Observation Bug
SwiftUI view doesn't observe the correct state path for ownership.

---

## Test Reproduction

1. Place a meeple on a grassland
2. Place an adjacent tile that extends the grassland
3. Observe: does new segment show same ownership?
4. If not, trigger resync and observe correction

---

## Related Bugs

- [BUG-003: Meadow Ownership Visual Desync](BUG-003-meadow-ownership-visual-desync.md)

---

## Notes

May be a SwiftUI view identity / state observation issue rather than topology bug.

---

## Findings

### Where the “ownership” visuals come from

- The board renders claimed features by drawing occupants from the topology snapshot:
  - `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
    - `drawMeepleOccupants(for:in:scale:topology:context:)`
    - Uses `TopologySnapshot.tileFeatures[coordinate]` → `FeatureID` → `TopologySnapshot.features[featureID].occupants`

### How topology updates reach the UI

- The game loop emits `GameAction.updateTopology(TopologySnapshot)` on:
  - tile placement (`GameLoopSaga.placeTile`)
  - meeple/hut placement (`GameLoopSaga.placeMeeple` / `placeHut`)
  - scoring cleanup (e.g., returning meeples via `clearTribeMembers`)
- `GameBoardState` stores this in `@Published var topology: TopologySnapshot?`.

### Likely failure mode

- Rendering depends on the topology snapshot changing, but the visual layer is a single `Canvas`.
- The symptom (“some segments only update after resync”) is consistent with missing/insufficient render invalidation for topology-only changes (board tiles unchanged).

### Proposed fix (UI/state invalidation first)

- Add an explicit “topology revision” render token that increments on every `GameAction.updateTopology`.
- Use that token to force the board `Canvas` to redraw when topology changes (without touching `TopologyManager.swift`).
