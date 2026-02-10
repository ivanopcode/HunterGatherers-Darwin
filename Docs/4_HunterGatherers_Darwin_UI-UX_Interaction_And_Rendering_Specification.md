# UI/UX Interaction & Rendering Specification
**Project:** Carcassonne: Hunters & Gatherers (2020 Edition)
**Document:** 4.0
**Scope:** Rendering Pipeline, Coordinate Systems, Input Handling, Asset Standards

---

## 1. Coordinate Systems & Transformations

To handle an "Infinite Board" on a finite screen, we must strictly separate the **Logical Space** from the **Screen Space**.

### 1.1 The Three Spaces
1.  **Grid Space (Logical):**
    *   **Unit:** Integer `(x, y)`.
    *   **Origin:** `(0, 0)` is the Start Tile.
    *   **Usage:** Used by `GameState`, `TopologyManager`, and `Networking`.
    *   **Data Type:** `Vector2i` (Hashable).

2.  **World Space (Canvas):**
    *   **Unit:** Points (CGFloat).
    *   **Base Tile Size:** `128pt` x `128pt` (at 1.0 zoom).
    *   **Calculation:** `WorldPoint = GridPoint * 128`.
    *   **Usage:** Used for layout calculation and hit-testing relative to the board center.

3.  **Screen Space (Render):**
    *   **Unit:** Points (CGFloat).
    *   **Origin:** Top-Left of the device screen.
    *   **Usage:** Input events (Taps, Drags) occur here.

### 1.2 The Viewport State
We require a `UIState` entity to manage the camera.

```swift
public struct ViewportState: Equatable {
    public var offset: CGPoint = .zero // Pan position
    public var zoom: CGFloat = 1.0     // Scale factor (0.5x to 3.0x)
    public var screenSize: CGSize      // Current device bounds
    
    // Transform: Screen -> World
    func toWorld(_ screenPoint: CGPoint) -> CGPoint {
        return (screenPoint - offset) / zoom
    }
    
    // Transform: World -> Screen
    func toScreen(_ worldPoint: CGPoint) -> CGPoint {
        return (worldPoint * zoom) + offset
    }
}
```

---

## 2. Rendering Strategy: SwiftUI Canvas

We will use `Canvas` for immediate-mode rendering to ensure 60fps performance with 100+ tiles. `LazyVGrid` is insufficient for 2D scrolling.

### 2.1 The Render Loop
The `BoardView` subscribes to `GameState` (for tile data) and `ViewportState` (for camera).

**Draw Order:**
1.  **Culling:** Calculate the `VisibleWorldRect` based on Viewport. Filter `GameState.grid` to find only tiles intersecting this rect.
2.  **Background:** Clear canvas with "Tabletop" texture.
3.  **Layer 1 - Tiles:**
    *   Iterate visible tiles.
    *   Draw `Image(tile.assetID)` at `toScreen(tile.worldPos)` with `rotation`.
4.  **Layer 2 - Highlights (Conditional):**
    *   If `Phase == PLACEMENT`, draw "Ghost Slot" highlights at valid empty coordinates.
5.  **Layer 3 - Meeples/Huts:**
    *   Iterate occupied features on visible tiles.
    *   Draw `Image(meeple.assetID)` at `toScreen(tile.worldPos + feature.anchorOffset)`.
    *   *Note:* Meeple rotation is independent of tile rotation (Meeples always stand upright, Hunters always lie flat aligned to screen).

---

## 3. Input Mechanics (Hot-Seat)

Input handling is divided by **Game Phase**. The UI View intercepts gestures and dispatches Relux Actions.

### 3.1 Phase: Tile Placement (Draft)
*   **UI State:** `DraftingTile` is visible in a HUD element (bottom center).
*   **Gesture:** `DragGesture` on the HUD Tile.
*   **Visual Feedback:**
    *   As user drags, convert `FingerPos` $\to$ `WorldPos` $\to$ `GridPos`.
    *   **Snap-to-Grid:** If `GridPos` is a valid placement candidate (queried from Core Logic), snap a "Ghost Tile" to that grid cell.
    *   If invalid, show red tint or hide ghost.
*   **Action:**
    *   **Tap (on HUD):** Rotates the draft tile 90°.
    *   **Release (on Board):** If valid snap, dispatch `GameAction.placeTile(id, coord, rotation)`.

### 3.2 Phase: Meeple Placement
*   **Context:** The tile is now placed. The camera centers on this tile.
*   **Visual Feedback:**
    *   The UI queries the `TileDefinition` for **Visual Anchors** (see Section 5).
    *   Draw semi-transparent "Ghost Meeples" (or "Plus Icons") on every valid, unoccupied feature anchor on that specific tile.
*   **Interaction:**
    *   **Tap:** User taps a "Ghost Meeple".
    *   **Confirmation:** The Ghost turns opaque/solid. A "Confirm" button appears in the HUD.
*   **Action:** Dispatch `GameAction.placeMeeple(type, featureIndex)`.

### 3.3 Navigation (Pan/Zoom)
*   **Gesture:**
    *   **Pan:** A pan gesture updates the camera offset.
    *   **Pinch:** A pinch gesture updates the camera zoom and keeps the pinch location anchored (no “drift”).
    *   **Double‑tap‑drag zoom:** Double‑tap, hold on the second tap, then drag up/down to zoom (Maps-style).
        *   The drag maps to zoom in log2 space (zoom “levels”), then applies a power curve so small drags allow fine
            control while larger drags accelerate.
        *   Direction mapping (swipe up = zoom in/out) is configurable (Apple Maps vs Google Maps feel).
*   **Constraint:** This updates local `UIState` only. It does not generate `GameAction` events (performance optimization).
*   **Tuning:** See `Docs/DevNotes/GameBoard_DoubleTapDragZoom.md` for parameters and default values.

---

## 4. Visual Assets Pipeline

### 4.1 Naming Convention
Strict naming is required for dynamic asset loading.
*   **Regular Tiles:** `tile_reg_{ID}.pdf` (e.g., `tile_reg_001.pdf`).
*   **Menhir Tiles:** `tile_men_{ID}.pdf`.
*   **Meeples:** `meeple_{color}_{type}.pdf` (e.g., `meeple_red_stand.pdf`, `meeple_blue_lying.pdf`).
*   **Huts:** `hut_{color}.pdf`.

### 4.2 File Format
*   **Type:** PDF (Vector).
*   **Configuration:** "Preserve Vector Data" checked in Xcode Asset Catalog.
*   **Reasoning:** Allows infinite zoom without pixelation.

### 4.3 Tile Composition
The raw tile assets should **exclude** the following, which are rendered dynamically:
*   Valid placement highlights.
*   Score popups.
*   Meeples/Huts.
*   *Note:* Animals and Menhirs **ARE** part of the static tile image.

---

## 5. Data Extension: Visual Anchors

To solve the "Ambiguous Click" problem (Step 3.2), we extend the JSON Schema from the SDD to include **Visual Anchors**.

**JSON Addition:**
```json
{
  "id": "REG_001",
  // ... existing logic data ...
  "visual_anchors": {
    "features": [
      { 
        "feature_index": 0, // Matches the logic connection index
        "type": "RIVER",
        "anchor_x": 0.5,    // 0.0 = Left, 1.0 = Right
        "anchor_y": 0.5     // Center of tile
      },
      {
        "feature_index": 1,
        "type": "GRASS",
        "anchor_x": 0.2,
        "anchor_y": 0.8     // Bottom-Left corner
      }
    ]
  }
}
```

**Usage:**
1.  Logic determines Feature 1 is empty.
2.  UI reads `anchor_x: 0.2`.
3.  Render draws a clickable "Ghost Meeple" at `TileOrigin.x + (128 * 0.2)`.

---

## 6. Implementation Roadmap (UI)

1.  **Step 1: Asset Import:** Set up Asset Catalogs with placeholders.
2.  **Step 2: Canvas Renderer:** Implement `BoardView` drawing the grid.
3.  **Step 3: Viewport Logic:** Implement Zoom/Pan state and math.
4.  **Step 4: Interaction Layer:** Implement Drag-to-Place logic.
5.  **Step 5: Anchor System:** Implement the JSON parsing for visual anchors and the "Ghost Meeple" overlay.

## 7. Debug & Development Rendering (Skeleton Mode)

To facilitate rapid development and logic verification before final assets are available, the engine must support a **Skeleton Render Mode**.

### 7.1 Concept
In this mode, the `Canvas` renderer ignores the Asset Catalog. Instead, it procedurally draws the logical representation of the `TileDefinition` and `BoardState`. This visualizes the "Brain" of the game directly.

### 7.2 Tile Visualization Rules
Each 128x128 tile is rendered as a colored square with specific overlays representing its data:

1.  **Base Terrain (The "Plus" Shape):**
    *   Draw a central "+" shape (width 40pt) to represent connectivity.
    *   **Colors:**
        *   `FOREST`: Dark Green.
        *   `RIVER`: Blue.
        *   `GRASS`: Light Green / Yellow.
    *   *Logic:* If `NorthEdge == FOREST`, draw the top arm of the "+" in Dark Green.

2.  **Connectivity Lines (The Internal Graph):**
    *   Draw thin white lines connecting the edges based on `InternalConnections`.
    *   *Example:* If North connects to West (Forest), draw a white curve from Top-Center to Left-Center.

3.  **Feature Text Labels:**
    *   Overlay small text at the `VisualAnchor` coordinates.
    *   **Format:** `"{Type}:{ID}"` (e.g., "R:104", "F:99").
    *   *Purpose:* Allows dev to verify if two adjacent tiles actually merged into the same Feature ID.

4.  **Asset Markers:**
    *   **Fish:** Draw a small Blue Circle with text count (e.g., "🐟 2").
    *   **Animals:** Draw colored dots (Mammoth=Brown, Tiger=Orange) at random positions within the Grassland area.
    *   **Menhir:** Draw a Grey Rect in the Forest area.

### 7.3 Debug Overlays
The Skeleton Mode should support toggleable layers:

*   **Layer A: Grid Coordinates:**
    *   Draw `(x, y)` text in the center of every tile.
*   **Layer B: Feature ID Map:**
    *   Color-code features. E.g., all segments belonging to "River System 55" are tinted Red.
*   **Layer C: Valid Placement Hints:**
    *   Highlight open edges on the board fringe.
    *   Green Border = "Valid Slot".
    *   Red Border = "Invalid Slot".

### 7.4 Implementation Requirement
The `BoardView` shall have a toggle:
```swift
var renderMode: RenderMode = .assets // or .skeleton

// In Canvas draw loop:
if renderMode == .skeleton {
    drawDebugTile(tile, context)
} else {
    drawAssetTile(tile, context)
}

```

### 7.5 Skeleton Overlay Legend
To keep the debug render self-documenting we standardize the glyphs painted on each tile:

1. **Edge colors.** Colored strips along N/E/S/W mirror `TileDefinition.edges` (blue = river, green = forest, yellow = grassland) so orientation issues are visible instantly.
2. **Connection paths.** Semi-transparent white diagonals are drawn for every `TileDefinition.connections` entry. Each one is labeled `#<connection.id>`; matching IDs across adjacent tiles indicate that those segments belong to the same runtime feature.
3. **Visual anchors.** Solid white dots mark the normalized `visual_anchors.features` coordinates, rotated with the tile. These become the hit targets for meeple/hut placement.

`GameBoardView.draw(tile:at:in:tileSize:)` references this legend inline so engineers can cross-check what each overlay element represents without leaving the file.
