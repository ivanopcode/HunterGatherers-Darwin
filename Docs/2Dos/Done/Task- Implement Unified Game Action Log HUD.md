# Task: Implement Unified Game Action Log HUD

## Context
Currently, game events (tile placements, scoring, meeple actions) are scattered across console logs, temporary banners, or ephemeral state changes. We need a persistent, user-accessible **Action Log HUD** to provide a complete history of the game session. This is critical for user understanding of complex scoring events (like river system closures) and for debugging game flow.

This HUD will exist as a standalone UI component in a new, isolated Swift Package module, ensuring zero dependencies on the core game engine logic.

## Scope of Work
1.  **Module Creation:** Create a new Swift Package `Modules/GameHUD` (or `Modules/ActionLog`).
2.  **Data Modeling:** Define a generic `ActionLogEntry` model within this package that represents UI-ready event data (icon, title, description, timestamp, player color).
3.  **UI Implementation:** Build the `ActionLogView` using SwiftUI. It should be a scrollable, collapsible list overlay.
4.  **Integration:** Wire the main app to map `GameAction`s and `GameEffect`s into these generic HUD models and inject them into the view.

---

## Technical Details & Hints

### 1. New Module Structure (`Modules/ActionLog`)
This module should be purely UI and Data models. It must **not** import `HunterGatherersCore`.

```swift
// Package.swift
.library(name: "ActionLog", targets: ["ActionLog"]),

// Sources/ActionLog/Models/LogEntry.swift
public struct LogEntry: Identifiable, Equatable {
    public let id: UUID
    public let timestamp: Date
    public let category: LogCategory
    public let message: String
    public let detail: String?
    public let accentColor: Color // SwiftUI Color, or a primitive wrapper
    
    public enum LogCategory {
        case placement, meeple, scoring, system
        public var iconName: String { ... } // SF Symbol name
    }
}
```

### 2. The View (`ActionLogView`)
*   **Design:** A floating panel (glassmorphism style) or a side drawer.
*   **Behavior:** Auto-scroll to bottom on new entries.
*   **Interactivity:** Tap an entry to expand details (if any).

### 3. Integration (The "Adapter" Pattern)
In the main app (`HunterGatherers-iOS`), you will need a mechanism to listen to the Relux stream and convert game-specific types into `ActionLog.LogEntry`.

*   **Scoring Events:** Convert `ScoreEvent` $\to$ `LogEntry(category: .scoring, message: "Red scored 12", detail: "Forest (3 tiles, 2 mushrooms)")`.
*   **Placements:** `placeTile` $\to$ `LogEntry(category: .placement, message: "Yellow placed tile", detail: "Rotation: 90°")`.

---

## Plan & Subtasks

### Subtask 1: Create ActionLog Module
**Scope:**
1.  Generate `Modules/ActionLog` via `swift package init`.
2.  Add to `HunterGatherers.xcodeprojless`.
3.  Define the `LogEntry` model and `LogCategory` enum.
4.  Implement a basic `ActionLogList` SwiftUI view that accepts `[LogEntry]`.

**Definition of Done:**
*   Module compiles.
*   Xcode Preview shows a dummy list of actions.

### Subtask 2: UI Polish & Animation
**Scope:**
1.  Style the list: Translucent background (`.ultraThinMaterial`), rounded corners.
2.  Add specialized rows:
    *   **Scoring:** Bold points, player color tint.
    *   **System:** Gray/Subtle text.
3.  Implement a "Toggle" button (like the existing Eye icon) to show/hide this specific log.

**Definition of Done:**
*   The view looks polished and matches the game's aesthetic.

### Subtask 3: App Integration (The Wiring)
**Scope:**
1.  In `GameBoardState` (or a new dedicated `ActionLogState`), add a `@Published var logs: [LogEntry]`.
2.  In `GameBoardState.reduce`, catch relevant `GameAction`s:
    *   `.didScoreFeature`
    *   `.updateBoard` (infer placement from change?) OR better: listen to the `GameEffect` dispatching via a middleware or just log explicitly in the Saga.
    *   *Recommendation:* Add a generic `GameAction.logAction(LogEntry)` to the reducer so Sagas can explicitly push pre-formatted logs.
3.  Update `GameLoopSaga` to dispatch `.logAction(...)` at key moments (Placement, Meeple, Scoring).

**Definition of Done:**
*   Playing the game populates the HUD list with real-time events.

---

## Acceptance Criteria
1.  **Isolation:** The `ActionLog` module does not import `HunterGatherersCore`.
2.  **Completeness:** The log shows: Tile Placements, Meeple/Hut Placements, Scoring Events (with point values), and Bonus Turn triggers.
3.  **Persistence:** The log persists for the duration of the session (it doesn't clear between turns).
4.  **Performance:** The list handles 100+ entries without UI hitching (use `LazyVStack`).

**Ready to start?** I can generate the code for Subtask 1 (The Module Structure) now.
