# RESEARCH-001: River System Connectivity

| Field | Value |
|-------|-------|
| **ID** | RESEARCH-001 |
| **Type** | Research |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-river-topology` (`fix/river-topology`) |
| **Created** | 2026-01-30 |

---

## Context

Multiple bugs may stem from river system topology issues:
- [BUG-002: Canoe Scoring Incorrect](BUG-002-canoe-scoring-incorrect.md)
- [BUG-008: Hut Placement Shows Segment-Only Indicators](BUG-008-hut-placement-indicators.md)

---

## Questions to Investigate

1. Are all river segments entering the same lake unified to same `systemID`?
2. Does `unifySystemIDs()` handle all lake tile configurations?
3. Test case: 3-way lake tile with rivers on all arms — does it produce single `systemID`?

---

## Background

### Dual ID System

The codebase uses two identifiers for rivers:

| ID | Purpose | Scope |
|----|---------|-------|
| `FeatureID` | Meeple placement blocking | Per-segment (fishermen blocked by lakes) |
| `systemID` | Hut scoring | Per-system (huts score entire connected system) |

### Expected Behavior

When a lake connects multiple river segments:
- Each segment retains unique `FeatureID` (meeple blocking)
- All segments share same `systemID` (hut scoring)

---

## Files to Review

- `Modules/HunterGatherersCore/Sources/.../Topology/TopologyManager.swift`
  - `unifySystemIDs()` implementation
  - Lake tile processing
- `Modules/HunterGatherersCore/Sources/.../Models/Feature.swift`
  - `systemID` property (line 19)
- `Modules/HunterGatherersCore/Tests/` — existing topology tests

---

## Test Cases to Write

### TC1: Simple Lake With Two Rivers
```
River -- Lake -- River
```
- Both river segments should have same `systemID`
- River segments should have different `FeatureID`

### TC2: Three-Way Lake
```
     River
       |
River--Lake--River
```
- All three segments should have same `systemID`
- All three segments should have different `FeatureID`

### TC3: Chain of Lakes
```
River -- Lake -- River -- Lake -- River
```
- All segments should have same `systemID`
- All segments should have different `FeatureID`

---

## Investigation Steps

1. Read `TopologyManager.swift` and trace `unifySystemIDs()` logic
2. Review existing tests for river/lake topology
3. Add test cases listed above if missing
4. Debug failing tests to find root cause
5. Document findings

---

## Related Bugs

- [BUG-002: Canoe Scoring Incorrect](BUG-002-canoe-scoring-incorrect.md) — lakes not counted
- [BUG-008: Hut Placement Indicators](BUG-008-hut-placement-indicators.md) — indicators segment-only

---

## Notes

This research may reveal a single root cause for multiple bugs.

---

## Findings

### Topology: `FeatureID` vs `systemID` is correct

- River connections get a unique `FeatureID` (per-segment / meeple blocking) and a per-feature `systemID` (for hut scoring).
- When integrating a **lake tile** (`tile.definition.hasLake`), `TopologyManager.integrate(...)` calls `unifySystemIDs(primary:others:)` for all river arms on that tile:
  - **Does not merge** the arms (keeps distinct `FeatureID`s)
  - **Does** sync the same `systemID` across all arms (hut scoring)
- When **river features connect across tiles**, `TopologyManager.join(...)` merges the river features and uses `mergeSystemIDs(primary:rhs:)` to propagate the unified `systemID` across the merged system.

### Tests already cover the key lake case

- `TopologyManagerTests.riverIntoLakeArmDoesNotClose` asserts:
  - A 3-way lake produces distinct river `FeatureID`s (per-arm)
  - All arms share a single `systemID` (single river system for huts)

### Root cause likely outside topology (scoring + UI)

- **BUG-002 (Logboat / canoe scoring):** `GameLoopSaga.resolveImmediateActions` currently counts lakes by summing `Feature.lakeCount` only for river features on the placed logboat tile. This:
  - misses lakes elsewhere in the same river `systemID`
  - double/triple-counts the logboat tile’s own lake (one per arm) on multi-arm lake tiles
- **BUG-008 (Hut placement indicators):** `GameLoopSaga.buildMeeplePlacementOptions` currently deduplicates hut targets by `systemID` (and suppresses river segments when a `.riverSystem` feature is present on the tile), which prevents hut indicators from appearing on all river arms that share the same `systemID`.

### Recommendation for fixes

- For canoe/logboat: compute **unique lake count** using `terminatingLakes` across **all river features with the same `systemID`**, then score `2 * lakeCount`.
- For hut indicators: expose hut targets per river connection on the active tile, while still using `systemID` for “system already has a hut” validation.
