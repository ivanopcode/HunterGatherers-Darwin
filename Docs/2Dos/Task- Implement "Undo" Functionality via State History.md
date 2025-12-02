# Task: Implement "Undo" Functionality via State History

## Context
In a local "Hot-Seat" game or during single-player testing, players often make mistakes or want to test different strategies. Since the game engine is deterministic and the `GameState` can generate a complete `GameStateSnapshot`, we can implement an "Undo" feature by maintaining a history stack of previous turn states.

**Architectural Challenge:**
The `GameLoopSaga` holds some private state that isn't currently in `GameState` (specifically, the specific order of `TileDefinition.ID`s remaining in the `deck`). To support Undo, we must ensure **all** state required to resume the game is captured, and the `TopologyManager` (which maintains an internal graph) is correctly synchronized upon restoration.

## Scope of Work
1.  **State Capture:** Define a comprehensive `UndoPoint` struct that captures the `GameStateSnapshot` plus the `GameLoopSaga`'s internal deck state.
2.  **History Management:** Modify `GameLoopSaga` to push an `UndoPoint` to a stack at the beginning of every turn (before drawing a tile).
3.  **Restoration Logic:** Implement an `.undo` Effect/Action chain that:
    *   Pops the last `UndoPoint`.
    *   Restores the `GameState`.
    *   Restores the Saga's internal deck.
    *   **Crucial:** Rebuilds the `TopologyManager`'s internal graph from the restored Board to ensure future placements are valid.
4.  **UI:** Expose an "Undo" button in the Debug Menu or HUD.

---

## Technical Details & Hints

### Relevant Files
*   `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/State/GameState.swift`
*   `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift`
*   `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Actions/GameAction.swift` (and `GameEffect`)
*   `Modules/HunterGatherersCore/Sources/HunterGatherersCore/Topology/TopologyManager.swift`

### Implementation Guidelines

#### 1. Defining the Memento
Create a private struct inside `GameLoopSaga` (or a file in `Models/`) to hold the restore point.
```swift
struct TurnMemento: Sendable {
    let gameState: GameStateSnapshot
    let deck: TileDeckSet // You need to ensure the Saga's private deck state is captured here
    let activePlayerIndex: Int
    // Add any other Saga-private vars that change turn-to-turn (e.g. isBonusTurn)
}
```

#### 2. Rebuilding Topology
The `TopologyManager` is an actor with internal state (`parents`, `featureData`). When we restore an old `BoardSnapshot` via Undo, the `TopologyManager` will still hold the *newer* (now invalid) features.
*   **Strategy:** On Undo, call `await topologyManager.reset()`. Then, iterate through all tiles in the restored `BoardSnapshot` and re-run `integrate(tile:board:)` sequentially.
*   *Optimization:* While strict reconstruction is O(N), for N=95 tiles this is negligible (sub-millisecond). It is safer than trying to implement a "rollback" logic in the graph.

#### 3. Deck State
Currently, `GameLoopSaga` has:
```swift
private var deck: TileDeckSet = ...
```
You need to ensure this specific array of IDs is saved/restored so that if a player Undoes and redraws, they get the **same** tile (unless we intentionally want to shuffle, but standard Undo implies deterministic restore).

---

## Subtasks & Plan

### Subtask 1: Infrastructure & Action Definition
**Scope:**
1.  Define `GameEffect.requestUndo`.
2.  Define `GameAction.restoreState(GameStateSnapshot)` (reducer handling).
3.  Expose the `TileDeckSet` in `GameState` OR prepare the `GameLoopSaga` to handle the history stack internally. (Recommendation: Keep history in Saga to avoid bloating `GameState` with heavy snapshots).

**Definition of Done:**
*   Compilable `GameEffect.requestUndo`.
*   `GameState` reducer handles `.restoreState`, replacing its properties with those from the snapshot.

### Subtask 2: Implement Snapshotting in Saga
**Scope:**
1.  Add `private var history: [TurnMemento] = []` to `GameLoopSaga`.
2.  In `advanceTurn()` or `drawNextTile()`, before any state mutation occurs:
    *   Capture `await state.snapshot()`.
    *   Capture local `self.deck`.
    *   Append to `history`.
3.  Limit history size (e.g., max 10 turns) to prevent memory issues, though likely unnecessary for this scale.

**Definition of Done:**
*   Stepping through the game in the debugger shows the `history` array growing by 1 each turn.

### Subtask 3: Implement Restoration Logic
**Scope:**
1.  Handle `GameEffect.requestUndo` in `GameLoopSaga`.
2.  Guard: If `history` is empty, log/return.
3.  Pop the last `memento`.
4.  **Restore Saga State:** `self.deck = memento.deck`, `self.activePlayerIndex = memento.activePlayerIndex`, etc.
5.  **Rebuild Topology:**
    *   `topologyManager.reset()`
    *   Loop `memento.gameState.board.tilesMap` (sorted by placement order if possible, or just arbitrary order works for Union-Find usually, but insertion order is safer for ID determinism).
    *   Call `integrate`.
6.  **Restore Store:** Dispatch `GameAction.restoreState(memento.gameState)`.

**Definition of Done:**
*   Unit test: Play 3 moves. Trigger Undo. Assert `currentTile` matches the tile from move 3. Assert `board` tile count reduced by 1.

### Subtask 4: UI Integration
**Scope:**
1.  Add a Button in `GameBoardView` (or the Debug Menu) labeled "Undo".
2.  Button dispatches `GameEffect.requestUndo`.
3.  Disable button if history is empty (requires exposing "canUndo" boolean to State, or just letting the tap be a no-op).

**Definition of Done:**
*   Clicking "Undo" visually reverts the board and the HUD to the previous turn's state.

---

## Acceptance Criteria
1.  **State Consistency:** After Undo, the Board, Scores, and Player Hands are exactly as they were at the start of the previous turn.
2.  **Topology Integrity:** New placements after an Undo correctly merge with existing features (proving `TopologyManager` was correctly rebuilt).
3.  **Deck Determinism:** Undoing and redrawing gives the *same* tile as before (the deck order is preserved).
4.  **Menhir Handling:** Undoing a turn that triggered a Menhir bonus correctly reverts the logic flow (e.g., `isBonusTurn` flag is restored).
