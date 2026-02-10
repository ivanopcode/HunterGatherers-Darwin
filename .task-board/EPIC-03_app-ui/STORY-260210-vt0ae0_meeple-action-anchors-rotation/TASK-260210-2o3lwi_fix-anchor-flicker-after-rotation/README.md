# Fix meeple anchor flicker after rotation

## Description
While in .meepleAction with a staged tile (pre-commit), rotating the tile can cause meeple/hut placement anchors to briefly display the previous rotation’s visual/state (e.g., a green immediate-return anchor flashes even though the rotated orientation no longer qualifies). This looks like stale SwiftUI view state/identity reuse across rotation updates.

## Scope
Investigate how active-tile anchor VMs are built and diffed across rotations (MeepleActionMenusOverlay + GameBoardLogic). Ensure anchor view identity is stable and derived from the current rotated connection/feature, and that any derived flags (e.g., immediate-return eligibility) update atomically with rotation. No changes to core placement rules.

## Acceptance Criteria
- Repro: repeatedly rotate the staged tile in .meepleAction; anchors never flash a previous-rotation state
- Anchor color/role/availability matches the current rotation on the first rendered frame after each rotation
- Rapid consecutive rotations remain stable (no intermittent stale frames)
- Add a regression test for anchor VM mapping across rotations (preferred) or document a deterministic manual QA script
