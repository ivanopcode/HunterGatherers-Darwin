# IMPR-004: Always Show Available Meeple Count

| Field | Value |
|-------|-------|
| **ID** | IMPR-004 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-visual-polish` (`ui/visual-polish`) |
| **Created** | 2026-01-30 |

---

## Summary

Display remaining meeple/hut count in score area at all times, not just during placement phase.

---

## Current Behavior

Meeple count only visible during meeple placement decision phase.

---

## Expected Behavior

Player score display always shows inventory:

```
Alice: 24 pts | Meeples: 3 | Huts: 2
```

Or with icons:
```
Alice: 24 | 🧍×3 | 🛖×2
```

---

## Technical Context

- Inventory model: `Player.swift:17-25` -> `PlayerInventory(meepleCount, hutCount)`
- Default: 5 meeples, 3 huts per player
- Score display already exists in UI

---

## Implementation Notes

1. Extend score display component to include inventory
2. Read from player's current inventory state
3. Update on meeple/hut placement and return

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Models/Player.swift`
- `HunterGatherers-iOS/App/UI/` (score display component)

---

## Design Options

### Option A: Inline with Score
```
Alice: 24 pts (3/5 meeples, 2/3 huts)
```

### Option B: Icon-Based
```
Alice: 24 | 🧍3 | 🛖2
```

### Option C: Separate Row
```
Alice: 24 pts
       Meeples: ●●●○○  Huts: ●●○
```

---

## Related

- [IMPR-008: Smart Slot Filtering Based on Inventory](IMPR-008-smart-slot-filtering.md)

---

## Notes

Helps players plan ahead by always knowing available resources.
