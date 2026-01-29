# BUG-004: Forest Scoring With Mushrooms May Be Incorrect

| Field | Value |
|-------|-------|
| **ID** | BUG-004 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Open |
| **Worktree** | `HG-forest-scoring` (`fix/forest-scoring`) |
| **Created** | 2026-01-30 |

---

## Summary

Forest with mushroom bonus tiles awarded incorrect points (28 instead of expected 16).

---

## Observed Case

5-tile closed forest, 2 tiles with mushroom bonus:
- Expected: `(5 x 2) + (2 x 3) = 16 points`
- Actual: `28 points`

---

## Expected Behavior

Forest scoring formula: `(tile_count x 2) + (mushroom_count x 3)`

---

## Technical Context

- Forest scoring formula: `(memberTiles.count * 2) + (mushrooms * 3)` — `FeatureScorer.swift:28`
- Need to verify: Is `mushrooms` count per-feature correct?
- Could mushrooms be double-counted across tile connections?
- Asset locality rule (see CLAUDE.md): mushrooms should be scoped to specific connections, not tile root

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/FeatureScorer.swift`
- `Specs/tile_db.json` (mushroom placement on tiles)

---

## Debugging Actions

1. Add logging to forest scoring
2. Dump `memberTiles.count` and `mushrooms` values at score time
3. Verify mushroom counts in tile_db.json for affected tiles

---

## Reproduction Steps

1. Close a forest with 5 tiles
2. Ensure 2 of the tiles have mushroom bonus
3. Observe score awarded vs expected

---

## Related

- None

---

## Notes

May be related to asset locality — mushrooms might be counted per-tile-connection instead of per-tile.
