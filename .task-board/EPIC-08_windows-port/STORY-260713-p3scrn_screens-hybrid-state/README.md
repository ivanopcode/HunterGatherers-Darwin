# Phase 3 — Screens + hybrid presentation state

## Description
Re-implement the remaining screens (setup, HUD/sidebar, meeple/hut menus, end-game, splash) in the
SDL3 immediate-mode layer. Implement the §4B hybrid: poll authoritative `GameState`/`MultiplayerEngine`
snapshots read-only; own camera/focus/forms/popups/overlays/prefs in `WindowsLocalUIState`; wire text
input/IME + keyboard focus. Replace SF Symbols with a bundled icon set.

## Acceptance Criteria
- Full single-device game loop on Windows: splash → setup → hot-seat play → scoring → end game.
- Local UI state lives in `WindowsLocalUIState`; no `@Published` dependency; writes stay Relux effects.
- Frame cadence ~60 Hz active / ~10–15 Hz idle.
