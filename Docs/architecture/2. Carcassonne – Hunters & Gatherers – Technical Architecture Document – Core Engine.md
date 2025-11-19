# Technical Architecture Document: Core Engine
**Project:** Carcassonne: Hunters & Gatherers (2020 Edition)
**Version:** 2.2 (Updated Rendering & Testing Strategies)
**Scope:** Data Structures, Algorithms, & Software Architecture

---

## 1. Architectural Style & Principles

We will utilize a **Domain-Driven Design (DDD)** approach, strictly separating the **Core Domain** (Rules, State, Logic) from the **Presentation Layer** (UI, Animations, Input).

### 1.1 The Core Pattern: Simulation Loop
The engine functions as a discrete, event-driven simulation.
1.  **Model:** Pure data classes representing the board state (The "Truth").
2.  **Controller (Engine):** A State Machine that mutates the Model based on inputs.
3.  **View (External):** Subscribes to `StateChanged` events to render the board.

### 1.2 SOLID Principles Application
*   **Single Responsibility Principle (SRP):**
    *   `Tile`: Holds data (North=Forest). Does *not* know how to score itself.
    *   `ScoringCalculator`: Pure logic class that accepts a `Feature` and returns an `Integer`.
*   **Open/Closed Principle (OCP):**
    *   The `ScoreVisitor` or `ModifierStrategy` should allow adding new Menhir abilities (e.g., a future expansion) without modifying the core `Board` class.
*   **Liskov Substitution Principle (LSP):**
    *   `MenhirTile` must be interchangeable with `RegularTile` in all placement algorithms.
*   **Interface Segregation Principle (ISP):**
    *   `IPlaceable`: Interface for placing tiles.
    *   `IScorable`: Interface for calculating points.
    *   Separating these prevents the UI from accessing internal scoring logic.

---

## 2. Data Structures

### 2.1 The Spatial Grid: Hash Map
Because the board can grow infinitely in any direction, a 2D Array is inefficient.
*   **Structure:** `HashMap<Coordinate, TileInstance>`
*   **Key:** `Coordinate { x: Integer, y: Integer }` (Must implement deterministic `HashCode`).
*   **Value:** `TileInstance` (Reference object).
*   **Complexity:**
    *   **Lookup:** $O(1)$ average.
    *   **Neighbor Check:** $O(1)$ (Compute N/E/S/W keys and query map).

### 2.2 Feature Topology: Union-Find (Disjoint Set)
To track Forests and River Systems, we will use a **Disjoint Set Union (DSU)** data structure. This allows for near-constant time merging of features.

*   **Structure:** A Global Graph Registry.
*   **Node:** `FeatureID` (Integer).
*   **Operations:**
    *   `MakeSet(FeatureID)`: Creates a new feature.
    *   `Union(FeatureID A, FeatureID B)`: Merges two features when a tile connects them.
    *   `Find(FeatureID)`: Returns the "Root" ID of the connected component.
*   **Meta-Data Storage:** The Root Node of the DSU stores the aggregated data:
    *   `TotalTiles`, `MeepleCounts`, `OpenEdgeCount`, `IsMenhirPresent`.

### 2.3 The Tile: Flyweight Pattern
Since tile data is static and repeated, we split it to save memory and ensure consistency.
*   **Flyweight (Intrinsic State):** `TileDefinition`
    *   Immutable. Loaded from JSON. Shared across all instances.
    *   Contains: `Edges`, `AssetCounts`, `InternalConnectivity`.
*   **Context (Extrinsic State):** `TileInstance`
    *   Mutable. Unique per board placement.
    *   Contains: `Position`, `Rotation`, `RefToDefinition`.

---

## 3. Algorithms & Logic

### 3.1 Placement Validation Algorithm
*   **Input:** `CandidateTile`, `Coordinate`, `Rotation`.
*   **Process:**
    1.  Calculate `RotatedEdges` for the Candidate.
    2.  Iterate 4 Neighbors (N, E, S, W).
    3.  **Guard:** If `NeighborMap` is empty at all 4 spots $\rightarrow$ Invalid (Must connect to something).
    4.  For each existing Neighbor:
        *   `OppositeEdge` = Neighbor's edge facing Candidate.
        *   If `Candidate.Edge != OppositeEdge` $\rightarrow$ Return `False`.
    5.  Return `True`.

### 3.2 The Topology Merge (The "Join" Step)
Executed immediately after valid placement.
*   **Context:** New Tile has internal paths (e.g., "North Forest connects to West Forest").
*   **Algorithm:**
    1.  **Internal Mapping:** Create temporary Feature pointers for the new tile's N, E, S, W edges based on `InternalConnectivity`.
    2.  **Neighbor Connection:**
        *   Look at North Neighbor.
        *   If Neighbor exists: `Union(NewTile.NorthFeature, Neighbor.SouthFeature)`.
        *   Repeat for all directions.
    3.  **Update Aggregates:**
        *   Update the new Root's `OpenEdgeCount`.
            *   *Logic:* `NewOpenEdges = (Sum of OldOpenEdges) - 2` (because two edges just kissed and closed).
        *   Sum `FishCount`, `MushroomCount`, etc.

### 3.3 Pit Trap Optimization (Knapsack Variation)
For Final Scoring of Grasslands with a Pit Trap.
*   **Input:** List of Animals in Zone A (Trap Area) and Zone B (Rest of Field), Tiger Count.
*   **Goal:** Maximize Points.
*   **Greedy Algorithm:**
    1.  `TigersRemaining = TigerCount`
    2.  **Step 1: Cheap Kills.** While `TigersRemaining > 0` AND `ZoneB.Deer > 0`:
        *   Remove 1 Deer from Zone B.
        *   Decrement `TigersRemaining`.
    3.  **Step 2: Expensive Kills.** While `TigersRemaining > 0` AND `ZoneA.Deer > 0`:
        *   Remove 1 Deer from Zone A.
        *   Decrement `TigersRemaining`.
    4.  **Step 3: Score.**
        *   `Score += ZoneA.Animals * 2.0`
        *   `Score += ZoneB.Animals * 1.0`

### 3.4 Impossible Move Detection
If a player draws a tile, we must verify if it *can* be placed.
*   **Naive Approach:** Check every empty spot on the board. (Expensive).
*   **Optimized Approach (Boundary Set):**
    *   Maintain a `HashSet<Coordinate>` of "Open Slots" (empty cells adjacent to placed tiles).
    *   Iterate only `Open Slots`.
    *   For each slot, check 4 rotations.
    *   If 1 valid match found $\rightarrow$ Stop (Move is possible).
    *   If loop finishes with 0 matches $\rightarrow$ Impossible.

---

## 4. Module Architecture

The codebase should be organized into these distinct modules:

### 4.1 `Core.Models` (Data Layer)
Contains the Plain Old Data (POD) structures.
*   `TileDefinition` (JSON Schema mapping)
*   `TileInstance`
*   `Player`
*   `BoardState` (Holds the Grid and DSU)

### 4.2 `Core.Logic` (The Engine)
Contains the pure functions and rules.
*   `TopologyManager`: Handles `Union-Find` operations and graph updates.
*   `Validator`: Performs legality checks for Tiles and Meeples.
*   `Scorer`: Implements the Visitor pattern to visit Features and calculate scores based on Enums (e.g., `Scorer.Visit(RiverSystem)`).
*   `TurnManager`: The Finite State Machine (Phase 1 $\rightarrow$ Phase 7).

### 4.3 `Core.State` (State Management)
*   `GameController`: The Singleton/Instance that holds the `BoardState`.
*   **Event Bus:** A Publisher/Subscriber system.
    *   `Events`: `TilePlaced`, `TurnEnded`, `ScoreUpdated`, `MeepleReturned`.
    *   *Purpose:* Decouples the Logic from the UI. The Logic fires `TilePlaced`, the UI listens and spawns a 3D model.

---

## 5. State Machine Implementation

The `TurnManager` should be implemented as a rigorous **Finite State Machine (FSM)** to prevent illegal moves (e.g., placing a Meeple before resolving a Logboat).

*   **State Enum:** `SETUP`, `DRAFT`, `PLACEMENT`, `IMMEDIATE_ACTION`, `MEEPLE_ACTION`, `SCORING`, `END_TURN`.
*   **Transitions:**
    *   `DRAFT` $\rightarrow$ `PLACEMENT` (Trigger: Player selects tile).
    *   `PLACEMENT` $\rightarrow$ `IMMEDIATE_ACTION` (Trigger: Logic detects Menhir Action).
    *   `PLACEMENT` $\rightarrow$ `MEEPLE_ACTION` (Trigger: Logic detects NO Menhir Action).
    *   `MEEPLE_ACTION` $\rightarrow$ `SCORING` (Trigger: Player places or passes).

---

## 6. Error Handling & Boundary Conditions

*   **Floating Point Precision:** Not required. All scores are Integers.
*   **Graph Cycles:** The River/Forest traversal algorithms must handle cycles (loops).
    *   *Solution:* The Union-Find data structure naturally handles cycles without infinite loops. A loop simply means Node A is already connected to Node B; the `Union` operation does nothing but the topology remains valid.
*   **Concurrency:** The Core Engine is **single-threaded**. State mutations must be atomic.

---

## 7. Persistence & Serialization

To support "Save/Load" or Network Play, the game state must be serializable.
*   **Format:** JSON or Binary.
*   **Manifest:**
    1.  **Seed/Deck Order:** List of TileIDs in the Random Stack.
    2.  **Move History:** An ordered list of `{TileID, Coordinate, Rotation, ActionParams}`.
*   **Replayability:** By saving the *Move History* rather than the *Full Board State*, we can reconstruct the game by re-running the `Core.Logic` engine from turn 0. This guarantees simulation integrity.

---

## 8. Rendering Architecture

To support an infinite grid with complex zoom and pan interactions, the rendering layer must utilize an **Immediate Mode** pattern.

### 8.1 Rendering Strategy
*   **Pattern:** Immediate Mode (Canvas/DrawRect).
*   **Rationale:** Retained mode (DOM/View hierarchies, e.g., `LazyVGrid`) incurs significant performance overhead when handling 2D spatial scrolling and zooming of hundreds of tile objects. Immediate mode allows the engine to submit drawing commands only for the visible viewport in a single pass.
*   **Data Flow:**
    1.  `BoardView` subscribes to `GameState` updates.
    2.  On update, `BoardView` invalidates the drawing context.
    3.  The Render Loop calculates the `VisibleRect` based on viewport offset/zoom.
    4.  The Loop queries `GameState.Grid` for tiles intersecting `VisibleRect`.
    5.  Tiles are drawn directly to the context.

---

## 9. Verification & Testing Strategy

Given the complexity of the topology and state management (Relux), testing must be stratified.

### 9.1 Unit Testing (Core Logic)
*   **Target:** `TopologyManager`, `ScoringCalculator`, `UnionFind`.
*   **Method:** Input $\rightarrow$ Expected Output.
*   **Scope:** Verify graph merging logic, cycle detection, and score arithmetic in complete isolation from the game loop.

### 9.2 Integration Testing (Game Loop)
*   **Target:** `GameLoopSaga`, `TurnManager`.
*   **Method:** Dispatch `Action` $\rightarrow$ Assert `State` Change.
*   **Example:** Dispatch `Action.PlaceTile` $\rightarrow$ Verify `BoardState.Forests` count increases and `CurrentPhase` transitions to `MeeplePlacement`.

### 9.3 UI Testing
*   **Target:** Navigation flows only.
*   **Constraint:** Do not use UI Tests to verify game rules. Game logic is verified in the Core layer via Unit/Integration tests.
