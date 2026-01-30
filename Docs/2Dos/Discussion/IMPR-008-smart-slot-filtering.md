# IMPR-008: Smart Slot Filtering Based on Inventory

| Field | Value |
|-------|-------|
| **ID** | IMPR-008 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-meeple-ux` (`fix/meeple-ux`) |
| **Created** | 2026-01-30 |

---

## Summary

Don't show meeple placement options for feature types the player can't place on due to empty inventory.

---

## Example Scenario

Player has: 0 meeples, 1 hut

Tile has: forest, grassland, river system

**Current:** May show all options regardless of inventory

**Expected:**
- Don't show forest placement option (requires meeple)
- Don't show grassland placement option (requires meeple)
- Show river system option (can place hut)

---

## Technical Context

- Slot building: `GameLoopSaga.swift:881-950+` -> `buildMeeplePlacementOptions()`
- Inventory check exists at line 627-630 but may not filter per-feature-type
- Meeples go on: forests (gatherer), grasslands (lying tribesman), rivers (fisherman)
- Huts go on: river systems only

---

## Implementation Notes

1. In `buildMeeplePlacementOptions()`:
   - Check feature type
   - Check required piece type (meeple vs hut)
   - Filter out options where inventory is empty for required piece

2. Only show features where placement is actually possible

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../Sagas/GameLoopSaga.swift`
- `Modules/HunterGatherersCore/GameLoopSources/.../Models/MeepleOptions.swift`

---

## Piece Type Mapping

| Feature Type | Piece Required |
|--------------|----------------|
| Forest | Meeple (gatherer) |
| Grassland | Meeple (lying tribesman) |
| River | Meeple (fisherman) |
| River System | Hut |

---

## Related

- [IMPR-004: Always Show Available Meeple Count](IMPR-004-meeple-count-display.md)

---

## Notes

Reduces UI clutter and prevents confusion about why placement "doesn't work".
