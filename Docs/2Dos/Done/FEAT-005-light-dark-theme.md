# FEAT-005: Light/Dark Theme Support

| Field | Value |
|-------|-------|
| **ID** | FEAT-005 |
| **Type** | Feature |
| **Priority** | Low |
| **Status** | Complete |
| **Worktree** | `HG-visual-polish` (`ui/visual-polish`) |
| **Created** | 2026-01-30 |

---

## Summary

Add proper light and dark theme variants for all UI elements.

---

## Current State

Unknown — may use system theme or fixed colors. Needs audit.

---

## Requirements

- Support iOS/macOS system appearance settings
- All UI elements should be readable in both modes
- Game board tiles remain as-is (artwork doesn't change)
- UI chrome (menus, overlays, scores) adapts to theme

---

## Implementation Notes

### SwiftUI

```swift
@Environment(\.colorScheme) var colorScheme
```

### Asset Catalog

- Define semantic colors with light/dark variants
- Use "Any Appearance" + "Dark" columns

### Colors to Define

| Semantic Name | Light | Dark |
|---------------|-------|------|
| `background` | White | Dark gray |
| `primaryText` | Black | White |
| `secondaryText` | Gray | Light gray |
| `accent` | App color | App color (adjusted) |
| `overlay` | White 80% | Black 70% |
| `cardBackground` | White | Dark gray |

---

## Files

- `HunterGatherers-iOS/App/UI/` (all views)
- Asset catalog (color definitions)
- New: Theme configuration

---

## Testing Checklist

- [ ] Main menu readable in both modes
- [ ] Game board overlays visible in both modes
- [ ] Score display readable in both modes
- [ ] Bottom sheet readable in both modes
- [ ] Settings screen readable in both modes
- [ ] Alert dialogs readable in both modes

---

## Related

- None

---

## Notes

Low priority polish item. Focus on bugs and core features first.
