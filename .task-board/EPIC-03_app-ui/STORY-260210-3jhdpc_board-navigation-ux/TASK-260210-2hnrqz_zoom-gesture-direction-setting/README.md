# Add zoom-drag direction setting

## Description
Add a user setting to choose double-tap-drag zoom direction (Apple Maps vs Google Maps) and persist it.

## Scope
Settings UI + persisted preferences. Expose an option for double-tap-drag zoom direction (Apple Maps: swipe up = zoom in; Google Maps: swipe up = zoom out).

## Acceptance Criteria
- Setting is visible in the app Settings screen and uses clear labels (Apple Maps / Google Maps, or equivalent).
- Default matches Apple Maps behavior (swipe up = zoom in).
- Preference is persisted across launches.
- Game board zoom gesture reads this preference from a single source of truth (no hard-coded inversion in the view).
