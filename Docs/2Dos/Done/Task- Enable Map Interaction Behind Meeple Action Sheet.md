# Task: Enable Map Interaction Behind Meeple Action Sheet

## Context & Motivation
**Current Behavior:** When the game enters the **Meeple Action** phase, the bottom sheet expands to a custom height (or `.medium`) to display placement options (e.g., "Place Hunter", "Place Hut"). At this point, the area behind the sheet becomes non-interactive (dimmed or hit-test disabled).
**User Friction:** Players often need to Pan or Zoom the board *while* the action menu is open to verify the extent of a feature (e.g., "Does this river connect to the lake?" or "How big is this forest?") before making a decision. Currently, they are locked out of the map until they dismiss or interact with the sheet.

**Goal:** Leverage iOS 16.4+ capabilities to allow users to manipulate the board (Zoom/Pan) even while the Action Sheet is presented at its `.medium` or custom "Action" height.

## Scope of Work

### 1. Update Container Configuration
Modify the `GameSheetView` configuration within the `GameBoard.Container` to relax the background interaction restrictions.

*   **File:** `HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift`
*   **Change:** Update the `.presentationBackgroundInteraction` modifier.
*   **Logic:** Instead of limiting interaction to just the `.peek` (minimized) state, allow interaction up through the `.medium` detent. This covers both the custom "Meeple Action" fraction (usually ~0.25 to 0.4) and the standard medium height.

### 2. Verify Detent Logic
Ensure that the `SheetDetent.meepleActionFraction` falls within the interaction range. Since `.medium` is typically 0.5, and our custom action fraction is calculated to be $\le 0.5$, `upThrough: .medium` is the correct setting.

## Technical Details

**Code Change:**
```swift
// HunterGatherers-iOS/App/UI/GameBoard/GameBoard+Container.swift

.sheet(isPresented: $isSheetPresented) {
    GameSheetView(state: state)
        // ... other modifiers ...
        // CHANGE THIS:
        .presentationBackgroundInteraction(.enabled(upThrough: .medium)) 
        // ...
}
```

## Definition of Done

1.  **Simultaneous Interaction:**
    *   Trigger a Meeple Action phase (place a tile).
    *   While the "Place Meeple" options are visible in the sheet, attempt to **Pinch-to-Zoom** and **Pan** the map area above the sheet.
    *   **Pass:** The map moves/zooms smoothly.
    *   **Pass:** The sheet stays open and interactive (buttons still work).
2.  **Safety Check:**
    *   Ensure that when the sheet is dragged manually to `.large` (full screen), background interaction is **disabled** (standard iOS behavior for `.large` detents when `upThrough: .medium` is set).
3.  **Visuals:** The background dimming view (scrim) should be removed or transparent for the enabled detents.
