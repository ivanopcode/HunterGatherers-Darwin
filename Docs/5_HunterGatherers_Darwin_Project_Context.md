# HunterGatherers-Darwin Project Context

## Project Overview
**HunterGatherers-Darwin** is a digital adaptation of the board game *Carcassonne: Hunters & Gatherers (2020 Edition)* for iOS and macOS.

The project is engineered with a strong emphasis on **Domain-Driven Design (DDD)** and **Unidirectional Data Flow (UDF)**, utilizing a custom state management library called **Darwin Relux**.

### Key Technologies
*   **Language:** Swift 6.0
*   **Platforms:** iOS 15+, macOS 12+
*   **Architecture:** Redux-like UDF (Darwin Relux)
*   **UI Framework:** SwiftUI (with immediate mode rendering for the game board)
*   **Dependency Management:** Swift Package Manager (SPM) via local checkouts managed by `xcgen`.
*   **Project Generation:** `xcodegen`

## Architecture

The codebase is split into two primary layers:

### 1. Core Engine (`Modules/HunterGatherersCore`)

This is a standalone, pure Swift module containing all game logic. It is strictly decoupled from `UIKit`/`SwiftUI`.

*   **Models:** `Tile`, `Feature`, `Player`, `BoardState`.
*   **Logic:** `TopologyManager` (Union-Find for feature connection), `Scorer` (Visitor pattern), `PlacementValidator`.
*   **State:** `GameLoopSaga`, `GameState`, `Actions`. Uses `Relux` for state management.
*   **Testing:** High coverage unit tests for topology and scoring logic.

### 2. Application Layer (`HunterGatherers-iOS`)

The composition root and UI layer.

*   **EntryPoint:** Bootstraps the Relux store and dependency injection container.
*   **UI:** SwiftUI views. The game board uses an **Immediate Mode** rendering pattern (Canvas/DrawRect) for performance on infinite grids, avoiding standard SwiftUI layout for the board itself.
*   **Wiring:** Connects `Core` state changes to UI updates.

## Build & Run Instructions

This project **does not** track the `.xcodeproj` file. You must generate it locally.

### Prerequisites
*   Xcode 15+
*   [Mint](https://github.com/yonaskolb/Mint) (`brew install mint`)

### Setup Sequence

1.  **Install Tooling:**
    ```bash
    mint bootstrap --link
    ```
2.  **Dependencies (copy/manual only):**
    We maintain local checkouts of Relux-related vendor libraries under `.packages-*`. Until those changes are merged upstream, `xcgen`’s `fetch` subcommand is prohibited (it can overwrite local vendor state, and is currently broken).

    Ensure this worktree has a valid `.packages` symlink pointing at a known-good `.packages-*` directory (copied from an existing worktree).
3.  **Generate Project:**
    Creates `TundraClans.xcodeproj`.
    ```bash
    xcgen TundraClans.xcodeprojless
    ```
4.  **Open Project:**
    ```bash
    open TundraClans.xcodeproj
    ```

## Development Conventions

*   **State Management:** All game state mutations **must** go through `Relux` Actions and Reducers. Never mutate models directly in Views.
*   **Logic Isolation:** UI code should never calculate scores or validate moves. It should only dispatch actions to the Core.
*   **Testing:**
    *   **Unit Tests:** Focus on `HunterGatherersCore` (Topology, Scoring).
    *   **UI Tests:** Limited to navigation flows. Logic verification happens in Core.
*   **Formatting:** Follows standard Swift style guides.
*   **Directory Structure:**
    *   `Modules/`: Internal Swift packages (Monorepo style).
    *   `.packages/`: External vendor dependencies.
    *   `Specs/`: JSON data files (e.g., Tile database).

## Key Files

*   `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/State/GameState.swift`: The central source of truth.
*   `Modules/HunterGatherersCore/Sources/HunterGatherersCore/Topology/TopologyManager.swift`: Core logic for connecting board features.
*   `HunterGatherers-iOS/App/EntryPoint/HunterGatherers+AppReluxContainer.swift`: Main DI and Store configuration.
*   `TundraClans.xcodeprojless`: XcodeGen configuration in JSON format with custom extention – source of build settings etc.

## Testing Standards & Architecture

To ensure test stability and correctness, especially for complex state-driven game logic, we follow strict patterns for isolating tests and verifying topology.

### 1. Isolated State Management (Relux)

By default, `Relux` uses a singleton pattern (`Relux.shared`) which causes race conditions and state pollution when running parallel unit tests. To fix this, we use **Dependency Injection** and **Factory Patterns** in our tests.

*   **Factory Pattern:** Tests must create a fresh, isolated `Relux` instance using a helper function (e.g., `makeRelux()`).
*   **Configuration:** The `Relux` initializer now accepts `bindToShared: Bool`. Tests must pass `false` to prevent overwriting the global singleton.
*   **Dispatcher Injection:** Sagas (like `GameLoopSaga`) must accept an injected `Dispatcher`. Tests must manually inject the isolated dispatcher from their local `Relux` instance into the Saga under test.
*   **Action Dispatch:** Tests must dispatch actions via `relux.dispatcher.actions { ... }` instead of the global `actions { ... }` helper.

**Example Test Setup:**

```swift
@MainActor
private func makeRelux() async throws -> Relux {
    // 1. Create isolated instance (bindToShared: false)
    let relux = await Relux(
        logger: Relux.Testing.Logger(),
        appStore: Relux.Store(),
        rootSaga: Relux.RootSaga(),
        bindToShared: false
    )
    
    // 2. Register modules
    let module = GameLoopModule()
    _ = await relux.register { module }
    
    // 3. Inject isolated dispatcher into Saga
    if let saga = module.sagas.first as? GameLoopSaga {
        await saga.injectDispatcher(relux.dispatcher)
    }
    
    return relux
}

// Usage in Test:
@Test func myTest() async throws {
    let relux = try await makeRelux()
    await relux.dispatcher.actions { 
        GameEffect.startGame(...) 
    }
    // Assertions...
}
```

### 2. Strict Topology Rules (Lakes & Rivers)

We enforce strict adherence to *Hunters & Gatherers* rules regarding topological connectivity:

*   **Meeples (Fishermen):** Are blocked by Lakes. River segments entering a lake are **distinct features** with unique `FeatureID`s. A fisherman on the North arm *cannot* move to the South arm.
*   **Huts:** Score the entire connected river system. River segments entering a lake share the same **`systemID`** (UUID).

**Testing Pattern:**
Tests verifying lake topology must assert **both** properties:

```swift
// Given a 3-way lake tile connected to a river:
#expect(riverFeatures.count == 3) // Distinct IDs (Meeple rule)

let systemIDs = Set(riverFeatures.compactMap { $0.systemID })
#expect(systemIDs.count == 1)     // Shared System (Hut rule)
```

### 3. Asset Locality

To prevent bugs where assets (Deer, Fish) are duplicated across disconnected features on the same tile (e.g., a "Split Grassland" tile), assets are strictly scoped to **Tile Connections**, not the Tile Definition root.

*   **Data Structure:** `TileConnection` struct contains `assets: TileAssets`.
*   **Topology Manager:** When creating a feature, it extracts assets *only* from the specific connection being processed.
*   **Verification:** Regression tests must confirm that `totalAnimals` matches the visual representation (e.g., 1 Deer on North, 0 on South = 1 Total, not 2).

### 4. Test Organization & Execution

The project uses a unified test plan (`HunterGatherers.xctestplan`) to run all tests from a single scheme.

#### Test Target Types

| Target | Type | Location | Description |
|--------|------|----------|-------------|
| `HunterGatherersCoreTests` | Package (hostless) | `Modules/HunterGatherersCore/Tests/` | Core logic: topology, scoring, tile validation |
| `HunterGatherersGameLoopTests` | Package (hostless) | `Modules/HunterGatherersCore/GameLoopTests/` | Game state, saga actions, Relux integration |
| `app-ios-tests` | Hosted | `HunterGatherers-iOS/Tests/` | App-specific logic requiring `@testable import HunterGatherers` |

**Hostless vs Hosted:**
- **Hostless tests** run without launching the app. Use for pure logic in Swift Packages.
- **Hosted tests** run inside the app process via `TEST_HOST`/`BUNDLE_LOADER`. Use when tests need access to internal app types via `@testable import`.

#### Running Tests

**Xcode:**

1. Select `app-ios` scheme
2. Product → Test (Cmd+U)

All tests from the test plan run together.

**CLI:**

```bash
# Run all tests via test plan
xcodebuild test \
  -project HunterGatherers.xcodeproj \
  -scheme app-ios \
  -testPlan HunterGatherers \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
| xcbeautify

# Run package tests directly (faster, no simulator)
cd Modules/HunterGatherersCore && swift test
```

#### Adding a New Swift Package Module

When creating a new Swift Package with tests:

1. **Create the package** in `Modules/YourPackage/` with test targets in `Package.swift`

2. **Add to project manifest** (`HunterGatherers.xcodeprojless`):
   ```json
   "packages": {
     "local-your-package": {
       "path": "Modules/YourPackage"
     }
   }
   ```

3. **Add dependency to app target** (if needed):
   ```json
   "dependencies": [
     {"package": "local-your-package", "product": "YourPackage"}
   ]
   ```

4. **Add tests to test plan** (`HunterGatherers.xctestplan`):
   ```json
   {
     "target": {
       "containerPath": "container:Modules/YourPackage",
       "identifier": "YourPackageTests",
       "name": "YourPackageTests"
     }
   }
   ```

5. **Regenerate project:**
   ```bash
   xcodegen generate --spec HunterGatherers.xcodeprojless
   ```

#### Adding a New Hosted Test Target

When tests need `@testable import` access to app internals:

1. **Create test directory:** `HunterGatherers-iOS/YourTests/`

2. **Add target to manifest** (`HunterGatherers.xcodeprojless`):
   ```json
   "your-tests": {
     "type": "bundle.unit-test",
     "platform": "iOS",
     "deploymentTarget": "17.0",
     "sources": ["HunterGatherers-iOS/YourTests"],
     "dependencies": [{"target": "app-ios"}],
     "settings": {
       "base": {
         "PRODUCT_BUNDLE_IDENTIFIER": "$(PROJECT_BUNDLE_ID_BASE).$(HOST_BUNDLE_IDENTIFIER_SUFFIX).your-tests",
         "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/HunterGatherers.app/HunterGatherers",
         "BUNDLE_LOADER": "$(TEST_HOST)",
         "GENERATE_INFOPLIST_FILE": "YES"
       },
       "groups": ["compilerSettings"]
     }
   }
   ```

3. **Add to scheme build targets** (optional, for explicit build):
   ```json
   "build": {
     "targets": {
       "app-ios": "all",
       "your-tests": ["test"]
     }
   }
   ```

4. **Add to test plan** (`HunterGatherers.xctestplan`):
   ```json
   {
     "target": {
       "containerPath": "container:HunterGatherers.xcodeproj",
       "identifier": "your-tests",
       "name": "your-tests"
     }
   }
   ```

   **Note:** The `identifier` may need to be the BlueprintIdentifier from the generated scheme. Open Xcode, add the test to the test plan via UI, then check the file for the correct identifier.

5. **Regenerate project:**
   ```bash
   xcodegen generate --spec HunterGatherers.xcodeprojless
   ```

## Debugging & Visualization

### 1. Debug Overlay
The `GameBoardView` includes a debug overlay that renders topology information directly on the tiles.
*   **Feature Badges (`F#`):** Show the Feature ID assigned by the Topology Manager.
*   **Status Dots:** Red dots indicate open connections; Green dots indicate closed/connected edges.
*   **Positioning Strategy:**
    *   **Debug Badges:** Use the **Geometric Center** of the connection's slots (calculated via `fallbackVisualAnchor`). This intentionally **ignores** the `visual_anchors` defined in JSON. This ensures the badge reflects the *code's* understanding of the topology, revealing mismatches between logic and assets.
    *   **Meeple Placement/Occupants:** Use the **JSON `visual_anchors`** if available. This allows artists to manually position "clickable" spots and meeples for visual polish.

## Version Control & Commit Conventions

We follow the **Standard Imperative Git Style**. This ensures the project history reads like a distinct changelog and matches the built-in conventions of Git tools.

### 1. The Imperative Mood
The subject line (first line) must be phrased as a command. To verify the format, the message must grammatically complete the sentence:
> "If applied, this commit will **[Your Subject Line]**"

*   ✅ **Good:** `Refactor topology manager to support dual-layer rivers`
*   ❌ **Bad:** `Refactored topology manager` (Past tense)
*   ❌ **Bad:** `Refactoring topology manager` (Continuous/Progressive)

### 2. Message Structure
To ensure readability in both CLI (`git log --oneline`) and GUI clients, strict separation between the summary and details is required.

*   **Subject (Line 1):** concise summary, under 50 characters ideal (max 72). No trailing period.
*   **Blank Line (Line 2):** Mandatory. This separates the header from the body.
*   **Body (Line 3+):** Detailed explanation. Focus on **why** the change was made, not just *how* (the code shows *how*). Wrap text at approx. 72 characters.

### 3. Agentic Workflow
When tasks are performed by an AI Agent:
1.  **Propose Command:** Upon completing a coding task, the agent must generate a **ready-to-paste** `git commit` command string in the output. Use multiple `-m` flags to separate the subject from the body.
    *   *Example:* `git commit -m "Fix hut placement validation logic" -m "Ensure the validation logic selects the specific anchor type (Hut vs Meeple) when a feature supports multiple piece types, preventing false negative 'Invalid hut anchor' errors."`
2.  **Message Body Is Mandatory:** Always include a body. Never use a single `-m` with only the subject; add at least one `-m` body that states the **why**.
3.  **Explicit Execution:** The agent must **never** execute the `git commit` command automatically. Commits happen only when explicitly requested by the user.
