# Gameplay UX & Multiplayer Polish Backlog

**Date:** 2026-01-30  
**Repo:** `HunterGatherers-Darwin` (Tundra Clans)

## Context
This SPEC captures a set of draft issues/improvements (mostly multiplayer + GameBoard UX) and formalizes them into
fully-specified `task-board` tasks so we can track scope, dependencies, and acceptance criteria in-repo.

## Goals
- Fix multiplayer correctness/UX regressions (seat colors, opponent follow camera, resync side effects).
- Improve GameBoard camera + in-hand tile UX to avoid accidental interactions and improve readability.
- Modernize feature overlay/debug visuals (abstract pictograms for active tile; full IDs in always mode).
- Improve logging UX and enable exporting logs for debugging.
- Investigate and fix critical rules bugs (forest closure detection + menhir bonus triggers).
- Improve endgame UX (final scoring visibility, winner notification, remove noisy banners).
- Make saved-game restore flow explicit and non-intrusive.

## Non-Goals
- Implementing the fixes in this SPEC immediately (this SPEC is for planning + task creation).
- Changing `Specs/tile_db.json` unless required by a fix (prefer code fixes + regression tests).

## Draft Items (source list)
1. Multiplayer can start with duplicate player colors.
2. Decide when to request notification permissions.
3. Multiplayer opponent auto-zoom: zoom-in should be ~50% of local-turn zoom; zoom-out only after opponent completes turn.
4. Auto-zoom sometimes stutters (brief pause); investigate and remove (suspected debug/icon rendering).
5. Increase how long the “last opponent move” notification stays visible.
6. Feature identifiers / icons are inconsistent across devices/turn ownership (incl. lake features); hide opponent feature icons on their turn.
7. Replace `F##` labels with abstract per-feature pictograms in “Active Tile” overlay mode; keep full IDs in “Always” mode.
8. Add a setting to prevent screen dimming/sleep during a game (default enabled).
9. During opponent turn: after tile placed but before follow-up action, show “opponent is thinking…” persistent banner.
10. Document how feature-icon positioning is determined (JSON visual anchors vs fallback), with code references.
11. Remove “Drag the tile onto the board” label; instead highlight the in-hand tile border in active player color at turn start.
12. In-hand tile preview should hide/show based on overlap with the board (animated, binary), avoiding semi-transparent interactive states.
13. If no follow-up actions are possible after placement, adjust camera so the whole placed tile is visible.
14. Logging menu: latest entries should appear at the top.
15. Logging menu: export logs to a file (minimal view-log + maximal captured stdout/debug output).
16. Critical: forests sometimes close incorrectly; menhir bonus triggers incorrectly (incl. on non-forest placements) and may repeat.
17. Endgame: unclear if river systems score after last tile; final scoring should be logged; remove orange banner; show winner notification.
18. Force/full resync should not be triggered by camera gestures; resync replay must suppress sounds/notifications/effects.
19. Saved game restore UX: don’t prompt immediately on entry; provide a dedicated “Saved Games” menu.

## Task Board Mapping
1. Multiplayer can start with duplicate player colors → `TASK-01` (STORY-01 / EPIC-05)
2. Decide when to request notification permissions → `TASK-02` (STORY-06 / EPIC-03)
3. Multiplayer opponent auto-zoom behavior → `TASK-03` (STORY-02 / EPIC-05)
4. Auto-zoom stutter investigation/fix → `TASK-04` (STORY-02 / EPIC-05)
5. Increase last opponent move banner duration → `TASK-05` (STORY-02 / EPIC-05)
6. Hide opponent feature overlays / make cross-device behavior consistent → `TASK-06` (STORY-02 / EPIC-05)
7. Replace `F##` labels with feature pictograms (Active Tile mode) → `TASK-07` (STORY-05 / EPIC-03)
8. Keep screen awake setting → `TASK-08` (STORY-06 / EPIC-03)
9. Opponent thinking banner during follow-up decision → `TASK-09` (STORY-02 / EPIC-05)
10. Document feature anchor coordinate sources → `TASK-10` (STORY-05 / EPIC-03)
11. In-hand tile border turn indicator (remove label) → `TASK-11` (STORY-04 / EPIC-03)
12. Hide/show in-hand tile on board overlap (binary + animated) → `TASK-12` (STORY-04 / EPIC-03)
13. Fit placed tile on screen when no actions → `TASK-13` (STORY-04 / EPIC-03)
14. Action log newest-first ordering → `TASK-14` (STORY-07 / EPIC-03)
15. Export logs (minimal + stdout capture) → `TASK-15` (STORY-07 / EPIC-03)
16. Forest closure + menhir bonus critical investigation/fix → `TASK-16` (STORY-10 / EPIC-01)
17. Final scoring logging + winner notification + banner removal → `TASK-17` (STORY-11 / EPIC-02)
18. Resync/replay: suppress side effects; avoid accidental triggers → `TASK-18` (STORY-03 / EPIC-05)
19. Saved games UX: dedicated menu instead of auto prompt → `TASK-19` (STORY-09 / EPIC-03)
