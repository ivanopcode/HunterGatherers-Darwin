# RESEARCH-001: River System Connectivity

| Field | Value |
|-------|-------|
| **ID** | RESEARCH-001 |
| **Type** | Research |
| **Priority** | High |
| **Status** | Open |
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
