# IMPR-007: Disable Meeple Menu at Extreme Zoom Out

| Field | Value |
|-------|-------|
| **ID** | IMPR-007 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-camera-system` (`feat/camera-system`) |
| **Created** | 2026-01-30 |

---

## Summary

When board is zoomed out significantly, don't show meeple placement menus — they're too small to interact with accurately.

---

## Current Behavior

Meeple menus appear at all zoom levels, even when tiles are tiny.

---

## Expected Behavior

At zoom < threshold (e.g., 0.5x), either:
- Auto-zoom to tile before showing menu, OR
- Skip menu and require user to zoom in first

---

## Technical Context

- Zoom range: min 0.25, max 4.0
- Zoom state tracked in camera logic
- Menu display in tile interaction handlers

---

## Implementation Notes

### Option A: Auto-Zoom Before Menu
1. On meeple phase at low zoom, auto-zoom to placed tile first
2. Then show meeple menu
3. User interacts with menu at comfortable zoom level

### Option B: Block Menu at Low Zoom
1. At low zoom, show toast: "Zoom in to place meeple"
2. Don't show menu until zoom is adequate
3. Or provide "Skip meeple" option only

### Suggested Threshold
- Below 0.5x zoom: require zoom in or auto-zoom

---

## Files

- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
- Tile interaction / menu presentation logic

---

## Related

- [IMPR-001: Auto-Zoom Toggle in Settings](IMPR-001-auto-zoom-toggle.md)
- [IMPR-006: Hide In-Hand Tile at High Zoom](IMPR-006-hide-in-hand-tile-zoom.md)

---

## Notes

Improves usability — tiny menus are frustrating to interact with, especially on phone screens.
