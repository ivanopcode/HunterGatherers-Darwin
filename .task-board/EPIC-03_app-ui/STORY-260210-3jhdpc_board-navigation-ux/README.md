# Board navigation UX

## Description
Improve board navigation with map-like zoom gestures and lightweight on-screen controls: double-tap + drag up/down zoom, configurable zoom direction (Apple Maps vs Google Maps), plus/minus zoom buttons, and a center/reset button that returns to the start tile.

## Scope
Game board camera interactions (zoom/offset) in SwiftUI. Add a user-facing setting for double-tap-drag zoom direction. Provide on-screen controls (+/- and center/reset) that work on iOS and macOS.

## Acceptance Criteria
- iOS: double-tap + drag up/down zooms in/out (map-like), without breaking existing pinch-to-zoom and pan.
- A setting exists to choose zoom-drag direction (Apple Maps mode vs Google Maps mode) and the gesture respects it.
- On-screen zoom controls show + and - circular buttons and a center/reset button; controls are minimalistic and match app styling (not debug UI).
- Center/reset button recenters camera on board origin tile (0,0) and resets to default zoom.
- Controls do not obstruct primary gameplay UI and respect safe areas on iPhone/iPad and macOS.
