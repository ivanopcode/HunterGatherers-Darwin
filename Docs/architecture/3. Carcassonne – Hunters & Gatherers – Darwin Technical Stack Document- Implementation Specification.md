This document defines the concrete technology stack, dependency graph, and implementation patterns for **Carcassonne: Hunters & Gatherers (2020 Edition)**. It strictly adheres to the provided **System Design Document (Version 2.1)** and utilizes the **Darwin Relux**.

---

# Darwin Technical Stack Document: Implementation Specification
**Project:** Carcassonne: Hunters & Gatherers (2020 Edition)
**Language:** Swift 6 (Strict Concurrency)
**Architecture:** Unidirectional Data Flow (UDF) via Relux
**Platform:** iOS 15+ / macOS 12+ (Universal)

---

## 1. Core Dependencies & Tooling

The project relies on a strict set of libraries managed via Swift Package Manager (SPM) and generated via XcodeGen.

### 1.1 Build Tools
*   **XcodeGen:** Used to generate the `.xcodeproj` file from a YAML specification (`project.yml`). This ensures no project file conflicts in version control and modular target definition.
*   **SwiftLint:** Enforces Swift 6 coding style and concurrency safety.

### 1.2 Runtime Libraries
| Library | Version | Purpose |
| :--- | :--- | :--- |
| **[darwin-relux](https://github.com/ivalx1s/darwin-relux)** | `8.1.0+` | Core UDF Architecture (Store, Sagas, Actions, Reducers). |
| **[swiftui-relux](https://github.com/ivalx1s/swiftui-relux)** | `~> 1.0` | SwiftUI bindings (`Relux.Resolver`, Environment injection). |
| **[swiftui-reluxrouter](https://github.com/ivalx1s/swiftui-reluxrouter)** | `~> 1.0` | Navigation management (`Router`, `ProjectingRouter`). |
| **[swift-ioc](https://github.com/ivalx1s/swift-ioc)** | `~> 2.0` | Asynchronous Dependency Injection container. |
| **[swift-collections](https://github.com/apple/swift-collections)** | `1.1.0+` | `OrderedDictionary` for deterministic game state storage. |
| **[swift-algorithms](https://github.com/apple/swift-algorithms)** | `1.2.0+` | Complex sequence operations (`chunked`, `uniqued`, `windows`). |

---

## 2. Module Structure (SPM)

The application is divided into distinct modules to enforce separation of concerns and compilation speed.

### 2.1 `Core` (Target)
*   **Dependencies:** `Relux`, `SwiftCollections`, `SwiftAlgorithms`.
*   **Content:**
    *   **Models:** `TileDefinition`, `TileInstance`, `Feature` (Graph Nodes).
    *   **Logic:** `TopologyManager` (Union-Find), `ScoringCalculator`, `PlacementValidator`.
    *   **State:** `GameState` (Relux Business State), `GameAction` (Enum).
    *   **Sagas:** `GameLoopSaga` (Orchestrates phases).

### 2.2 `UI` (Target)
*   **Dependencies:** `Core`, `SwiftUIRelux`, `ReluxRouter`.
*   **Content:**
    *   **Views:** `BoardView`, `TileView`, `MeepleView`, `ScoreboardView`.
    *   **Navigation:** `GameRouter` (Menu -> Lobby -> Game -> Results).
    *   **Modifiers:** Drag-and-drop handlers, Zoom/Pan gestures.

### 2.3 `App` (Target)
*   **Dependencies:** `Core`, `UI`, `SwiftIoC`.
*   **Content:**
    *   `App.swift` entry point.
    *   `IoC` Registry configuration.
    *   Static Asset Loader (JSON -> TileDefinitions).

---

## 3. State Management Implementation (Relux)

The game engine corresponds to the **State Machine** defined in the SDD.

### 3.1 The Store (`GameState`)
We will use a **BusinessState** actor to hold the canonical truth of the simulation.

```swift
import Relux
import OrderedCollections

public actor GameState: Relux.BusinessState {
    // MARK: - State Properties
    // OrderedDictionary ensures iteration order is deterministic for replays
    public var grid: OrderedDictionary<Coordinate, TileInstance> = [:]
    public var players: [PlayerColor: PlayerStats] = [:]
    public var currentPhase: GamePhase = .setup
    public var activePlayerIndex: Int = 0
    
    // Feature Graph (Union-Find Registry)
    public var forests: [FeatureID: ForestFeature] = [:]
    public var rivers: [FeatureID: RiverSystemFeature] = [:]
    
    // MARK: - Reducer
    public func reduce(with action: any Relux.Action) async {
        switch action as? GameAction {
            case let .tilePlaced(tile, coord, rot):
                self.grid[coord] = tile
                // Triggers purely data mutations. 
                // Complex logic (Merging features) is handled by Sagas calculating the result
                // and dispatching a 'topologyUpdated' action, or by the reducer calling a pure function.
            case let .topologyUpdated(newForests, newRivers):
                self.forests = newForests
                self.rivers = newRivers
            case let .phaseChanged(newPhase):
                self.currentPhase = newPhase
            // ... other cases
            default: break
        }
    }
    
    public func cleanup() async {
        self.grid.removeAll()
        self.currentPhase = .setup
    }
}
```

### 3.2 Sagas & Effects (`GameLoopSaga`)
Sagas handle the rules enforcement and side effects (like checking for closed forests).

```swift
public actor GameLoopSaga: Relux.Saga {
    private let topologyManager: ITopologyManager
    private let scorer: IScorer
    
    public init(topologyManager: ITopologyManager, scorer: IScorer) {
        self.topologyManager = topologyManager
        self.scorer = scorer
    }

    public func apply(_ effect: any Relux.Effect) async {
        switch effect as? GameEffect {
            case let .evaluatePlacement(tile, coord, rotation):
                // 1. Update Topology
                let newTopology = await topologyManager.merge(tile: tile, at: coord, rotation: rotation)
                
                // 2. Commit State
                await actions {
                    GameAction.tilePlaced(tile, coord, rotation)
                    GameAction.topologyUpdated(newTopology.forests, newTopology.rivers)
                }
                
                // 3. Check for Immediate Actions (Menhir)
                if let action = tile.definition.specialAction {
                    await action { GameAction.phaseChanged(.immediateAction(action)) }
                } else {
                    await action { GameAction.phaseChanged(.meeplePlacement) }
                }
                
            case .checkScoring:
                // Run scoring logic
                let closedFeatures = await topologyManager.findClosedFeatures()
                // ... dispatch score updates
        }
    }
}
```

### 3.3 Actions & Effects
*   **Action (`Relux.Action`):** Pure state mutations.
    *   `placeTile(TileInstance)`
    *   `addMeeple(Meeple)`
    *   `addScore(PlayerColor, Int)`
*   **Effect (`Relux.Effect`):** Triggers for logic processing.
    *   `validateMove(Coordinate, Rotation)`
    *   `calculateFeatureClosure`
    *   `autoSaveGame`

---

## 4. Data Layer Implementation

### 4.1 The Tile Flyweight (Data Structure)
We use `Swift.Codable` to load the static definitions, but runtime instances are lightweight structs.

```swift
// Static Definition (Loaded from JSON)
public struct TileDefinition: Sendable, Codable, Identifiable {
    public let id: String
    public let edges: [Direction: TerrainType] // N, E, S, W
    public let internalConnections: [Connection] 
    public let specialAction: SpecialAction?
}

// Runtime Instance
public struct TileInstance: Sendable, Identifiable {
    public let id: UUID
    public let definitionID: String // Pointer to Flyweight
    public let coordinate: Coordinate
    public let rotation: Int // 0, 90, 180, 270
    
    // Computed property helper
    public func edge(at direction: Direction) -> TerrainType {
        // Logic to rotate the definition's edges
    }
}
```

### 4.2 Topology: Union-Find (Disjoint Set)
To handle feature merging efficiently (`swift-collections` is not enough here, we need a graph):

```swift
public struct DisjointSet<T: Hashable>: Sendable {
    private var parent: [T: T] = [:]
    
    public mutating func union(_ a: T, _ b: T) {
        let rootA = find(a)
        let rootB = find(b)
        if rootA != rootB {
            parent[rootA] = rootB
        }
    }
    
    public mutating func find(_ i: T) -> T {
        if parent[i] == nil { parent[i] = i }
        if parent[i] != i {
            parent[i] = find(parent[i]!) // Path compression
        }
        return parent[i]!
    }
}
```

---

## 5. UI Implementation (SwiftUI + Relux)

### 5.1 Router Configuration
We use `ReluxRouter` to manage the high-level app flow.

```swift
// Navigation Pages
public enum AppRoute: Relux.Navigation.PathComponent {
    case mainMenu
    case lobby
    case gameBoard
    case endScreen(winner: PlayerColor)
}

// In UI Root
@EnvironmentObject var router: Relux.Navigation.Router<AppRoute>
```

### 5.2 The Game Board (Canvas)
Since the board is an infinite grid, we use `SwiftUI.Canvas` for performance or a `LazyVGrid` inside a `ScrollView` with `.magnificationGesture` for zooming.

*   **Optimization:** Only render tiles within the `visibleRect`.
*   **Interaction:** Tap gestures translate screen coordinates $\to$ Grid coordinates.

### 5.3 View-State Binding
Views observe the `GameState` via `Relux.UIState` projections (ViewModel pattern) to avoid re-rendering the whole board on minor updates.

```swift
@MainActor
public final class BoardViewModel: Relux.UIState, ObservableObject {
    @Published var visibleTiles: [TileInstance] = []
    
    public init(gameState: GameState) async {
        // Subscribe to GameState.grid changes
        // Map grid -> visibleTiles optimized for rendering
    }
}
```

---

## 6. Dependency Injection (SwiftIoC)

We configure the container in `App+Module.swift`.

```swift
extension Game.Module {
    static func buildIoC() -> IoC {
        let ioc = IoC()
        
        // Register Core Services
        ioc.register(ITopologyManager.self, lifecycle: .container) { TopologyManager() }
        ioc.register(IScorer.self, lifecycle: .container) { Scorer() }
        
        // Register Relux Components
        ioc.register(GameLoopSaga.self, lifecycle: .container) { 
            GameLoopSaga(
                topologyManager: ioc.get(by: ITopologyManager.self)!,
                scorer: ioc.get(by: IScorer.self)!
            )
        }
        
        return ioc
    }
}
```

---

## 7. Concurrency & Threading

*   **Logic:** All `BusinessState` and `Saga` logic runs on background actors.
*   **UI:** All `UIState` and `View` updates run on `@MainActor`.
*   **Safety:** Strict usage of `Sendable` for all data passed between Actions and Reducers.

---

## 8. Data Persistence

*   **Format:** JSON.
*   **Strategy:** Since the game is deterministic, we save the **Move History** (Stack of Actions), not the final board state.
*   **Replay:** To load a game, we instantiate a fresh `GameState` and replay the Action Stack through the Reducer.

```swift
struct SaveFile: Codable {
    let seed: Int
    let actions: [GameAction] // Must be Codable
}
```
