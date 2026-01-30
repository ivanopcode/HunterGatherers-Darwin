# IMPR-005: Feature Indicators Should Not Overlap Tile Symbols

| Field | Value |
|-------|-------|
| **ID** | IMPR-005 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-visual-polish` (`ui/visual-polish`) |
| **Created** | 2026-01-30 |

---

## Summary

Meeple placement indicators and feature badges should not cover important tile symbols (menhirs, special markers).

---

## Current Behavior

Indicators may overlap menhir stones or other tile artwork, making them hard to see.

---

## Expected Behavior

Indicator positioning avoids tile symbols. Use offset or alternative anchor points when conflicts occur.

---

## Technical Context

- Debug badges use geometric center via `fallbackVisualAnchor`
- Meeple placement uses JSON `visual_anchors` when available
- May need per-tile anchor adjustments in `tile_db.json`

---

## Implementation Notes

### Option A: Adjust Visual Anchors
- Review and update `visual_anchors` in tile_db.json
- Ensure anchors don't overlap important tile elements

### Option B: Smart Offset
- Detect when indicator would overlap menhir
- Apply automatic offset to avoid collision

### Option C: Alternative Rendering
- Render indicators with transparency
- Or render at edge of feature instead of center

---

## Files

- `Specs/tile_db.json` (visual anchor positions)
- `HunterGatherers-iOS/App/UI/GameBoard/` (indicator rendering)
- Debug overlay rendering logic

---

## Tiles to Review

Focus on tiles with:
- Menhir stones (special action tiles)
- Multiple features (split tiles)
- Small features that become crowded

---

## Related

- None

---

## Notes

Visual polish that improves readability during meeple placement.
