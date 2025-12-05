# Task: Refine Feature ID Debug Overlay (Tri-State Visibility)

## Context & Motivation
Currently, the Game Board allows toggling Feature IDs (e.g., `F12`) on/off globally via the `showDebugIndicators` boolean.
*   **ON:** Clutters the board with badges on every tile, making the game visually noisy.
*   **OFF:** Makes it difficult for developers/players to correlate the visual map with the "Meeple Placement" list in the HUD, which refers to features by ID.

**Goal:** We need a middle ground. We want to see Feature IDs **only on the active tile** during the Meeple Placement phase. This allows the player to map the HUD options (e.g., "Forest [F12]") to the specific segment on the tile they just placed, without polluting the rest of the board.

## Scope of Work

### 1. State Refactoring (`GameBoard+State.swift`)
Refactor the binary `showDebugIndicators` state into a tri-state Enum.

*   **Define Enum:** `DebugFeatureOverlayMode`
    *   `hidden`: No badges.
    *   `activeTileOnly`: Show badges only on the tile currently subject to Meeple Action.
    *   `alwaysVisible`: Legacy behavior (show on all tiles).
*   **Update State:** Replace `@Published var showDebugIndicators: Bool` with `@Published var featureOverlayMode: DebugFeatureOverlayMode`.
*   **Persistence:** Update `UserDefaults` handling to store/retrieve the raw string value of this enum. Handle migration gracefully (if key exists as Bool, map `true` → `alwaysVisible`, `false` → `hidden`).

### 2. Render Loop Update (`GameBoardView.swift`)
Modify the `Canvas` drawing loop to respect the new mode.

*   **Logic:** Inside the loop iterating `state.tiles`:
    *   If `mode == .alwaysVisible`: Draw debug info.
    *   If `mode == .hidden`: Do not draw.
    *   If `mode == .activeTileOnly`:
        *   Check if `state.phase == .meepleAction`.
        *   Check if the tile's coordinate matches `state.meepleHighlights.tileCoordinate`.
        *   Draw only if both are true.

### 3. HUD Updates (`GameHUDView.swift`)
The HUD displays buttons for placing meeples. These buttons currently conditionally append `[F#]` based on the debug flag.

*   **Update Logic:** The `label(for:)` function should append the Feature ID string if:
    *   `featureOverlayMode == .alwaysVisible` OR
    *   `featureOverlayMode == .activeTileOnly` (Since the HUD *is* the context for the active tile).

### 4. Debug Menu Update (`GameBoardView.swift` - `debugPanel`)
*   Replace the "Show Connections" Toggle with a `Picker` (Segmented Control) bound to the new enum.

---

## Technical Details

**File:** `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+State.swift`
```swift
// New Enum
enum FeatureOverlayMode: String, CaseIterable, Identifiable {
    case hidden = "Hidden"
    case activeTile = "Active Tile"
    case always = "Always"
    var id: String { rawValue }
}

// In GameBoardState
@Published var featureOverlayMode: FeatureOverlayMode = .activeTile // Default preference
```

**File:** `HunterGatherers-iOS/App/UI/GameBoard/GameBoardView.swift`
```swift
// Inside Canvas loop
for renderable in state.tiles {
    // ... drawing logic ...
    
    // Determine visibility
    let shouldDrawDebug: Bool
    switch state.featureOverlayMode {
    case .hidden: shouldDrawDebug = false
    case .always: shouldDrawDebug = true
    case .activeTile:
        shouldDrawDebug = (state.phase == .meepleAction) && 
                          (renderable.coordinate == state.meepleHighlights.tileCoordinate)
    }

    if shouldDrawDebug, let topologySnapshot {
        // ... call GameBoardDebugRenderer ...
    }
}
```

---

## Definition of Done

1.  **Defaults:** When the app launches fresh, the default mode is `.activeTile` (or whatever we decide, but logic must be robust).
2.  **Interaction:**
    *   **Phase: Placement:** No Feature IDs visible (Ghost tile doesn't need them yet, or optional).
    *   **Phase: Meeple Action:** The tile just placed shows `F#` badges. All other tiles are clean. The HUD buttons show `[F#]` text.
    *   **Phase: End Turn:** As soon as the player passes or places a meeple, the badges on the board disappear.
3.  **Legacy Support:** Selecting "Always" in the debug menu restores the original behavior (badges everywhere).
4.  **Persistence:** Relaunching the app remembers the selected mode.

## Step-by-Step Implementation Plan

1.  **Modify State:** Create the enum and replace the boolean in `GameBoardState`. Update `init` to load from UserDefaults.
2.  **Fix Compilation Errors:** The compiler will flag usages of `showDebugIndicators`.
    *   Fix `GameBoardView` (Debug Panel).
    *   Fix `GameHUDView` (Label generation).
3.  **Implement Logic:** Add the conditional check in the `GameBoardView` Canvas loop.
4.  **Verify:** Run the app, play a turn, observe the badges appearing/disappearing.

**Shall I generate the code changes for Step 1 (State Refactoring)?**
