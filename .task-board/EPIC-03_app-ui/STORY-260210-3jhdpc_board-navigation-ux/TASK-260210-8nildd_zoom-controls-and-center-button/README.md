# Add +/− zoom HUD and reset

## Description
Add on-screen + / - zoom buttons and a center/reset button that returns camera to origin (0,0) and default zoom.

## Scope
Game board overlay UI (SwiftUI): add a small control cluster with circular + and − buttons (map-like) and a center/reset button. Actions go through Relux container callbacks (no direct dispatch in views).

## Acceptance Criteria
- + and − buttons zoom in/out by a predictable step with animation.
- Center/reset button recenters on tile coordinate (0,0) and resets to the default zoom.
- Controls are subtle/minimalistic (e.g., thin icons in circles with material background) and consistent with app UI.
- Controls are placed so they don't overlap existing tile controls/menus and respect safe areas.
- Works on iOS and macOS (mouse/touch).
