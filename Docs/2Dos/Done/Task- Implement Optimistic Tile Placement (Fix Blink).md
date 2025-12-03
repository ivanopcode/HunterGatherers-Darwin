Yes, it is possible to fix the visual "blink" without moving the sorting logic to the main thread.

The blink happens because the UI clears the "Ghost Tile" (drag overlay) **immediately** when you lift your finger, but the "Real Tile" (from the game state) only appears **after** the background sorting is finished (which takes a few frames).

**The Solution: Optimistic Rendering**
We can instruct the UI to "keep drawing the ghost" at the dropped location until the real tile arrives in the game state. This bridges the visual gap created by the asynchronous background sorting.

### Task: Implement Optimistic Tile Placement (Fix Blink)

**Context:**
Placing a tile causes a brief visual flicker. This is because the drag overlay is removed immediately upon release, but the `GameBoardState` takes a moment to process the placement and sort the tiles on a background thread. To fix this without compromising the threading model, the UI must transiently persist the placed tile.

**Scope of Work:**
1.  **UI State:** Add a local state variable to `GameBoardView` to hold the "pending" tile:
    ```swift
    @State private var pendingPlacement: (tile: TileDefinition, coordinate: Coordinate, rotation: Rotation)?
    ```
2.  **Interaction Logic:** Update the `DragGesture.onEnded` handler:
    *   If the placement is valid, save the current drag details (tile, coord, rotation) into `pendingPlacement` *before* resetting the drag.
    *   This ensures the tile remains visible at the drop location.
3.  **Rendering:** Update the View body to render the `pendingPlacement` (using the existing `ghostOverlay` logic or similar) if it is not nil.
4.  **State Synchronization:** Add an `.onChange(of: state.tiles)` modifier:
    *   Check if `state.tiles` now contains a tile at `pendingPlacement.coordinate`.
    *   If yes, the "Real Tile" has arrived. Set `pendingPlacement = nil` to remove the temporary overlay.
5.  **Safety:** Add a safeguard to clear `pendingPlacement` if `state.placementMessage` becomes non-nil (indicating an error/rejection from the engine) to prevent a "stuck" ghost.

**Hints:**
*   File: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`.
*   The `pendingPlacement` overlay should look identical to the `ghostOverlay` (same transparency/style) or fully opaque to match the final tile. Using the fully opaque style is preferred for a smoother transition.

**Acceptance Criteria:**
*   Placing a tile transitions smoothly from "Drag" to "Placed" with **zero flickering**, even though sorting occurs in the background.
*   The sorting logic remains in the `actor` (no changes to `GameBoardState` threading).
*   The temporary ghost disappears automatically once the real tile is rendered.
