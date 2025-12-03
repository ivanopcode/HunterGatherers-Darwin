# Task: Fix Meeple "Ghosting" Artifacts on HUD Preview Tile

## Context & Root Cause Analysis
**Bug:** When a player places a meeple on the Start Tile (Coordinate `0,0`), that meeple incorrectly appears on the "Current Tile" preview in the bottom-right HUD.

**Technical Root Cause:**
The issue stems from an **Implicit Global State Dependency** in the rendering pipeline.
1.  **Coordinate Collision:** The `previewTile` view generates a dummy `BoardTile` instance for rendering. This instance defaults to coordinate `(0,0)` because it isn't part of the real board.
2.  **State Leak:** The `draw(tile:...)` function calls `drawMeepleOccupants`. Currently, `drawMeepleOccupants` reads from the **global** `topologySnapshot` (via the parent view's state).
3.  **Result:** When rendering the preview, the function queries the global topology for occupants at `(0,0)`. It finds the real meeples placed on the Start Tile and draws them on top of the preview tile.

## Scope of Work
Refactor the `GameBoardView` rendering logic to decouple it from the global state. The draw function must be pure regarding topology.

1.  **Refactor `draw(...)` Signature:**
    *   Modify `GameBoardView.draw(tile:at:in:tileSize:)` to accept an additional parameter: `topology: TopologySnapshot?`.
    *   Default this parameter to `nil` to ensure safety for previews.

2.  **Update `drawMeepleOccupants`:**
    *   Change this helper method to use the *passed-in* `topology` argument instead of capturing the class-level `topologySnapshot` or `state.topology`.

3.  **Update Call Sites:**
    *   **Main Board Loop:** Pass the live `state.topology`.
    *   **Preview/Ghost Overlay:** Pass `nil` (or omit the argument if defaulted).

## Relevant Files
*   `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`

## Implementation Hints

**`GameBoardView.swift` - `draw` method:**
```swift
// Change signature to:
private func draw(
    tile: BoardTile,
    at center: CGPoint,
    in context: inout GraphicsContext,
    tileSize: CGFloat,
    topology: TopologySnapshot? = nil // <--- Add this
) {
    // ... rendering code ...
    
    // Pass strictly the local argument, NOT the global state
    drawMeepleOccupants(..., topology: topology, ...) 
}
```

**`GameBoardView.swift` - Call sites:**
```swift
// 1. Main Canvas Loop:
draw(tile: tile, ..., topology: state.topology)

// 2. Preview/Ghost Overlays:
draw(tile: ghostTile, ..., topology: nil) 
```

## Acceptance Criteria / Definition of Done
1.  **Visual Verification:** Start a game, place a meeple on the Start Tile (0,0). The "Current Tile" preview in the HUD **must not** show that meeple.
2.  **Regression Check:** Meeples placed on the actual board **must still appear** correctly.
3.  **Code Quality:** The `draw` function no longer relies on implicit access to `state.topology` or `topologySnapshot`.
