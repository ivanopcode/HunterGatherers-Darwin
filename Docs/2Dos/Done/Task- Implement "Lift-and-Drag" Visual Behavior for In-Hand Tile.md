# Task: Implement "Lift-and-Drag" Visual Behavior for In-Hand Tile

## Context
**Current Behavior:** When a player drags the tile from the bottom-right HUD ("In-Hand"), a ghost tile appears on the board (following the drag), but the original tile remains visible in the HUD. This creates a "cloning" effect.
**Desired Behavior:** When the drag begins, the tile in the HUD should disappear (visually "lift off"). It should reappear only if the drag is cancelled or if the placement is invalid and the user releases.

## Scope of Work
1.  **State Tracking:** Introduce a state to track the active drag status of the specific tile gesture.
2.  **Gesture Binding:** Bind the existing drag gesture to this state.
3.  **Visual Feedback:** Modify the HUD tile to become transparent (invisible) while a drag is active.

## Technical Details & Hints

### Relevant File
*   `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`

### Implementation Steps

#### 1. Add Gesture State
Use `@GestureState` instead of `@State` for transient gesture data. It automatically resets to `false` when the gesture ends, which is safer than manually toggling booleans in `onChanged/onEnded`.

```swift
// In GameBoardView struct
@GestureState private var isDraggingTile: Bool = false
```

#### 2. Update `tileDragGesture`
Modify the existing computed property to update this state.

```swift
private var tileDragGesture: some Gesture {
    DragGesture(coordinateSpace: .global)
        .updating($isDraggingTile) { _, state, _ in
            state = true // Automatically sets isDraggingTile = true during drag
        }
        .onChanged { value in
            // ... existing logic ...
        }
        .onEnded { value in
            // ... existing logic ...
        }
}
```

#### 3. Apply Opacity Modifier
Locate `currentTilePreview` (around line 200). Apply the opacity change to the `previewTile(for: tile)` view.

**Crucial:** Use `.opacity(0)` instead of `if !isDraggingTile`. Removing the view from the hierarchy destroys the gesture recognizer attached to it, causing the drag to fail immediately. Opacity 0 keeps the view "present" for hit-testing and gesture tracking but makes it invisible.

```swift
previewTile(for: tile)
    .frame(width: previewSize, height: previewSize)
    .opacity(isDraggingTile ? 0 : 1) // Hide source when moving
    .gesture(tileDragGesture)
```

## Acceptance Criteria
1.  **Visual Cleanliness:** When the user starts dragging the tile, the card in the bottom-right HUD vanishes immediately.
2.  **Continuity:** The drag gesture continues uninterrupted (the ghost on the board follows the finger).
3.  **Restoration:** If the user drops the tile in an invalid spot, the HUD card reappears immediately.
4.  **Completion:** If the user drops the tile in a valid spot, the HUD card remains invisible (until the saga replaces `currentTile` with the next one or nil).
