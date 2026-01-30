# BUG-004: Forest Scoring With Mushrooms May Be Incorrect

| Field | Value |
|-------|-------|
| **ID** | BUG-004 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-forest-scoring` (`fix/forest-scoring`) |
| **Created** | 2026-01-30 |

---

## Summary

Forests that include mushroom bonus tiles can be over-scored when the tile DB encodes the *drawn mushroom count* instead of the *mushroom group count* used by scoring.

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
- Root cause: `tile_db_new.json` mushroom tiles had `assets.mushrooms: 3` even though the tile art uses **three drawn mushrooms** to represent **one mushroom group** (3 points).
- Fix: Treat these tiles as `mushrooms: 1` (group count) in YAML specs and regenerate `tile_db_new.json`.

---

## Files

- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/FeatureScorer.swift`
- `Specs/Tiles/*.yaml` (tile source of truth for `tile_db_new.json`)
- `Specs/tile_db_new.json`

---

## Debugging Actions

1. Add logging to forest scoring
2. Dump `memberTiles.count` and `mushrooms` values at score time
3. Verify mushroom counts in `tile_db_new.json` for affected tiles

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

Not an engine/scoring bug: the scoring formula is correct; the tile DB values were wrong for the mushroom bonus tiles in the `db_new` set.
