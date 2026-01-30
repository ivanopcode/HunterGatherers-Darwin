# BUG-006: Shaman Meeple Return UX Broken

| Field | Value |
|-------|-------|
| **ID** | BUG-006 |
| **Type** | Bug |
| **Priority** | High |
| **Status** | Complete |
| **Worktree** | `HG-meeple-ux` (`fix/meeple-ux`) |
| **Created** | 2026-01-30 |

---

## Summary

When activating shaman ability, selecting which meeple to return is confusing. Bottom sheet shows menu but doesn't allow intuitive map-based selection.

---

## Current Behavior

Shaman activation shows options in bottom sheet. Unclear how to select the correct meeple when multiple options exist.

---

## Expected Behavior

After activating shaman:
1. Map enters "selection mode"
2. User taps a meeple directly on the map
3. Tapped meeple shows SwiftUI Menu with "Return Meeple" option (similar to meeple placement flow during turn)

---

## Technical Context

- Shaman target model: `MeepleOptions.swift:44-60` -> `ShamanTarget(featureID, occupantIndex, player, piece)`
- Shaman resolution: `MenhirActionResolver.swift:48-58`
- Effect action: `GameEffect.swift:13` -> `.returnMeeple(ShamanTarget)`

---

## Files

- `Modules/HunterGatherersCore/GameLoopSources/.../Models/MeepleOptions.swift`
- `Modules/HunterGatherersCore/GameLoopSources/.../Actions/GameEffect.swift`
- `Modules/HunterGatherersCore/Sources/.../Logic/Scoring/MenhirActionResolver.swift`
- `HunterGatherers-iOS/App/UI/` (bottom sheet and tile interaction)

---

## Design Proposal

1. Add new game phase: `.shamanSelection`
2. Render returnable meeples with highlight/selection affordance
3. On meeple tap, show context menu with "Return Meeple" action
4. Dispatch `.returnMeeple(ShamanTarget)` on selection
5. Transition back to normal turn flow

---

## Reproduction Steps

1. Place a shaman menhir tile
2. Activate shaman ability
3. Try to select a specific meeple to return
4. Observe confusing UX in bottom sheet

---

## Related

- None

---

## Notes

UX should mirror the meeple placement flow — tap on board, show menu, confirm action.
