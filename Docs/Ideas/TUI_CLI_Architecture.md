# Concept: HunterGatherers TUI (Terminal User Interface)

This document outlines the architectural proposal for a Text-based User Interface (TUI) version of *HunterGatherers*. By leveraging the project's decoupled Core Engine and `Relux` state management, we can create a fully functional console-based game client that shares 100% of the business logic with the iOS/macOS app.

## 1. Motivation & Benefits

Why build a CLI/TUI version?

### A. Architectural Validation
The ultimate proof of a clean architecture is the ability to swap the UI layer without touching the business logic. Building a TUI forces us to strictly adhere to the separation between `HunterGatherersCore` (Logic) and `HunterGatherers-iOS` (Presentation). If the TUI works, our Core is truly platform-agnostic.

### B. Headless Testing & AI Training
A CLI interface is lightweight and extremely fast.
*   **AI Training:** We can run thousands of games per minute without the overhead of Core Animation, SwiftUI layout, or window management.
*   **Integration Testing:** We can write script-based integration tests (feeding text commands, parsing output) that are faster and less brittle than UI Automation tests.

### C. Developer Tooling
*   **Debug Mode:** A TUI can be used as a rich debugger running alongside the main app, or as a standalone tool to reproduce bugs by replaying specific game logs in a text environment.
*   **Server-Side:** If we add multiplayer, the server logic will essentially be this "headless" core. A TUI is the natural admin interface for a game server.

### D. Retro Aesthetics & Portability
*   A TUI client works over SSH. You can play *HunterGatherers* on a remote server, a Raspberry Pi, or inside a VS Code terminal.
*   It appeals to the "roguelike" aesthetic (Dwarf Fortress, Cataclysm: DDA).

---

## 2. Architecture: The "TUI-as-View" Pattern

The architecture mirrors the iOS app, replacing SwiftUI with a Terminal Renderer.

### The Stack
1.  **Core Layer (Shared):** `HunterGatherersCore` + `HunterGatherersGameLoop` + `Relux`.
    *   *Unchanged.* Logic, Models, State, Sagas.
2.  **Bridge Layer (Adapter):** `TUIState`.
    *   *New.* Adapts `GameState` into ASCII/ANSI representation.
3.  **Presentation Layer (View):** `TerminalRenderer`.
    *   *New.* Draws characters to `stdout` or uses a TUI library windowing system.
4.  **Input Layer (Controller):** `InputLoop` or `EventHandler`.
    *   *New.* Captures keyboard/mouse events and dispatches `GameAction`s.

### Data Flow (UDF)
1.  **User:** Presses `Arrow Right`.
2.  **Input Layer:** Detects key `→`.
3.  **Dispatcher:** Dispatches `GameAction.moveCursor(1, 0)` (Local UI state) or `GameEffect.placeTile(...)`.
4.  **Core/Saga:** Processes logic, updates `GameState`.
5.  **Store:** Publishes new state.
6.  **Bridge:** Receives state update.
7.  **Renderer:** Redraws the ASCII grid to the terminal.

---

## 3. Implementation Approaches

We can choose between a "Raw REPL" style or a "Rich TUI" style.

### Option A: The Raw REPL (Read-Eval-Print Loop)
*   **Style:** Command-line prompt (e.g., `bash` or `zsh`).
*   **Interaction:** Typing commands like `place 1 -2`, `rotate`, `pass`.
*   **Rendering:** Scrolling text. Every turn prints the board state again (like a log).
*   **Pros:** Trivial to implement. Zero dependencies. Great for scripting.
*   **Cons:** Hard to visualize the board (scrolling). Not "interactive".

### Option B: The Rich TUI (Recommended)
*   **Style:** Full-screen application (ncurses-style).
*   **Interaction:**
    *   **Cursor:** A blinking box or highlighted tile that moves with Arrow Keys.
    *   **Hotkeys:** `r` to rotate, `Enter` to place, `m` to open Meeple menu.
    *   **Mouse:** Clicking coordinates on the terminal grid (supported by modern terminals).
*   **Rendering:** Stationary UI. The board updates in place. Sidebars show scores.
*   **Libraries:**
    *   **ConsoleKit (Vapor):** Good for styled text, but maybe limited for full windowing.
    *   **SwiftTerm / Termbox:** Low-level control.
    *   **SwiftTUI:** Experimental SwiftUI-like syntax for terminal.

---

## 4. Mechanics & UX Design

### The Board (ASCII Grid)
We represent the tile grid using character cells.
*   **Scale:** One tile might be a 4x4 or 8x4 block of characters to allow detail.
*   **Visualization:**
    *   **Forest:** Green background or `#` characters.
    *   **River:** Blue background or `~` characters.
    *   **Meeple:** A distinct character (e.g., `M`, `H`) overlaid at the specific anchor position within the tile block.
    *   **Cursor:** An inverted-color box moving over the grid.

**Example Rendering (1 Tile):**
```text
+------+  <-- Border
|  ##  |  <-- Forest (North)
|      |  <-- Grass
|~ ~ ~ |  <-- River
+------+
```

### The Ghost Tile
When it's your turn:
1.  A "Ghost" tile appears under your cursor.
2.  Pressing `r` updates the ASCII art of the ghost instantly (local state update).
3.  Moving the cursor updates validity checks (e.g., turning the ghost Red if invalid, just like the iOS app).

### The HUD
A sidebar (e.g., on the right 30 columns) displays:
*   **Turn:** "Player: Red" (Colored text).
*   **Score:** "Red: 10 | Blue: 5".
*   **Deck:** "Regular: 72 | Menhir: 16".
*   **Log:** A scrolling area at the bottom showing game messages ("Invalid placement", "Red scored 8 points").

### Input Loop Design
Instead of `readLine()` blocking, we use an event loop (or library event handler):

```swift
func setupInput(dispatcher: Relux.Dispatcher) {
    tui.onKeyPress { key in
        switch key {
        case .arrowUp:
            // Move local cursor state
            localState.cursor.y -= 1
            render() // Immediate redraw of cursor
            
        case .char("r"):
            // Dispatch rotation
            Task { await dispatcher.action { GameEffect.setDraftRotation(...) } }
            
        case .enter:
            // Dispatch placement at current cursor
            Task { await dispatcher.action { GameEffect.placeTile(at: localState.cursor) } }
            
        case .char("q"):
            exit(0)
        }
    }
}
```

---

## 5. Sample Project Setup (`Package.swift`)

```swift
// Add new target
.executableTarget(
    name: "HunterGatherersCLI",
    dependencies: [
        "HunterGatherersCore",
        "HunterGatherersGameLoop",
        .product(name: "Relux", package: "darwin-relux"),
        // Optional: TUI Library
        // .product(name: "ConsoleKit", package: "console-kit")
    ]
)
```

## 6. Future Possibilities
*   **Remote Play:** Pipe `stdout` over SSH to play with a friend.
*   **AI Bot Arena:** A mode where the TUI just renders 4 AI bots playing against each other at 100x speed.
*   **Accessibility:** A text-based interface is inherently more accessible to screen readers (if designed with semantic output) than a Canvas-based UI.
