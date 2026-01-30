# IMPR-006: Hide In-Hand Tile at High Zoom

| Field | Value |
|-------|-------|
| **ID** | IMPR-006 |
| **Type** | Improvement |
| **Priority** | Medium |
| **Status** | Complete |
| **Worktree** | `HG-camera-system` (`feat/camera-system`) |
| **Created** | 2026-01-30 |

---

## Summary

When user manually zooms in close, hide the deck/in-hand tile overlay to reduce visual clutter.

---

## Current Behavior

In-hand tile always visible regardless of zoom level.

---

## Expected Behavior

At zoom levels > threshold (e.g., 2.0x), fade out or hide the in-hand tile display.

---

## Technical Context

- Zoom range: min 0.25, max 4.0
- DeckStackView renders in-hand tile
- Zoom state tracked in camera logic

---

## Implementation Notes

1. Pass current zoom level to DeckStackView
2. At zoom > threshold, apply fade animation
3. At zoom > higher threshold, hide completely
4. Fade back in when zooming out

### Suggested Thresholds
- Zoom 1.5x: Begin fade (opacity 1.0 -> 0.0)
- Zoom 2.0x: Fully hidden

---

## Files

- `HunterGatherers-iOS/App/UI/GameBoard/Subviews/DeckStackView.swift`
- `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`

---

## Related

- [IMPR-003: In-Hand Tile Grid Alignment](IMPR-003-in-hand-tile-grid-alignment.md)
- [IMPR-007: Disable Meeple Menu at Extreme Zoom Out](IMPR-007-disable-meeple-menu-zoom.md)

---

## Notes

When zoomed in close, user is likely examining the board detail — the in-hand tile overlay becomes visual noise.
