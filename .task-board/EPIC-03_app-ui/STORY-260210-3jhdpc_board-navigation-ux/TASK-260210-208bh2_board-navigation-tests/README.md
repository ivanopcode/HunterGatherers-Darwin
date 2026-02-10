# Add tests for camera + setting

## Description
Add regression tests for board camera zoom/reset behavior and settings wiring.

## Scope
Hosted app tests (HunterGatherers-iOS/Tests) or package tests where feasible: verify reset-to-origin + default zoom helpers and ensure zoom-direction preference is read correctly.

## Acceptance Criteria
- Tests cover: reset camera centers origin and uses default zoom.
- Tests cover: zoom direction setting toggles inversion used by double-tap-drag zoom logic (unit-tested helper preferred).
- Tests are deterministic and do not require launching full gameplay; use existing logic helpers or new small pure helpers.
