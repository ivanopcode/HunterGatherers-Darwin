# PROJECT_GUIDE.md

This file provides comprehensive guidance for human developers and AI agents working with the Tundra Clans codebase.

### Flight Logbook

Use `/logbook` to record important findings, root causes, architectural decisions, regressions, and anomalies to `LOGBOOK.md` at the project root. Agents should invoke this proactively — if you discovered something worth remembering across sessions, log it. Use `/logbook review` to read back the log before starting a new session or major task.

---

## Project Overview

** Tundra Clans** is a digital adaptation of the board game *Carcassonne: Hunters & Gatherers (2020 Edition)* for iOS and macOS.

The project is engineered with a strong emphasis on **Domain-Driven Design (DDD)** and **Unidirectional Data Flow (UDF)**, utilizing a custom state management library called **Darwin Relux**.

### Key Technologies

- **Language:** Swift 6.0
- **Platforms:** iOS 15+, macOS 12+
- **Architecture:** Redux-like UDF (Darwin Relux)
- **UI Framework:** SwiftUI (with immediate mode rendering for the game board)
- **Dependency Management:** Swift Package Manager (SPM) via local checkouts managed by `xcgen`
- **Project Generation:** `xcodegen` (via custom `xcgen` wrapper)

---

## Directory Structure

The project follows a modular monorepo-style structure:

| Directory | Description |
|-----------|-------------|
| `HunterGatherers-iOS/` | Main application target. Contains SwiftUI views, entry point, and platform-specific configurations. |
| `HunterGatherers-iOS/App/` | Composition root, dependency injection, and main app lifecycle. |
| `HunterGatherers-iOS/UI/` | SwiftUI views. Game board uses **Immediate Mode** rendering (Canvas/DrawRect) for performance on infinite grids. |
| `Modules/` | Internal Swift Packages containing core business logic (monorepo style). |
| `Modules/HunterGatherersCore/` | Swift Package for engine + game loop. |
| `Modules/HunterGatherersCore/Sources/` | Pure game logic: models, topology algorithms, scoring rules. |
| `Modules/HunterGatherersCore/GameLoopSources/` | Relux integration (Sagas, State, Actions) managing game flow. |
| `Modules/HunterGatherersCore/Tests/` | Unit tests for core engine. |
| `Modules/HunterGatherersCore/GameLoopTests/` | Unit tests for saga loop. |
| `Specs/` | Data definitions. |
| `Specs/tile_db.json` | Authoritative source for the 95 game tiles (1 start, 78 regular, 16 menhir). |
| `.packages/` | Vendor SwiftPM checkouts fetched by `xcgen`; treat as read-only. |
| `Docs/` | Design, architecture, and rendering references; skim before large changes to rules or UI. |
| `TundraClans.xcodeprojless` | XcodeGen manifest (JSON format with custom extension) — source of build settings. |

---

## Setup & Build

This project **does not** commit the `.xcodeproj` file. You must generate it locally.

### Prerequisites

1. **Xcode 15+** (Swift 6)
2. **Mint** (Package manager for Swift command-line tools)
   ```bash
   brew install mint
   ```

### Initialization Sequence

1. **Bootstrap Tooling** (one-time):
   ```bash
   mint bootstrap --link
   ```

2. **Install Repository Hooks**:
   ```bash
   xcgen install-hooks
   ```

3. **Dependencies**:
   The **Relux stack now uses versioned remote packages from the `relux-works` GitHub org** (public HTTPS), resolved normally by Xcode/SPM — they are no longer vendored:
   - `swift-relux` (product `Relux`) — from `9.2.0`
   - `swiftui-relux` (product `SwiftUIRelux`, re-exports `Relux` + `ReluxRouter`) — from `8.0.6`
   - `swiftui-reluxrouter` (product `ReluxRouter`) — from `11.0.3` (transitive via SwiftUIRelux)
   - `relux-connectionmonitor` (product `ConnectionMonitor`) — from `4.0.2`

   The remaining **non-Relux** vendor libraries (`darwin-foundationplus`, `darwin-keychainaccess`, `darwin-logger`, `swift-ioc`, `hapticshelper-ios`, etc.) are still local checkouts under `.packages-*`; for those, `xcgen`’s `fetch` subcommand stays **prohibited** (it can overwrite local vendor state, and is broken). The stale `.packages-*/darwin-relux`, `swiftui-relux`, `swiftui-reluxrouter`, `relux-connectionmonitor` checkouts are now unused (from the archived `ivalx1s` org) and can be deleted.

   - Prefer creating new worktrees with dependencies **copied** (see below).
   - If you need to bootstrap a worktree manually, copy a known-good `.packages-*` directory into the worktree and ensure `.packages` points at it.

4. **Generate Xcode Project** (creates `TundraClans.xcodeproj`):
   ```bash
   xcgen TundraClans.xcodeprojless
   ```

5. **Open Project – for Human operators**:
   ```bash
   open TundraClans.xcodeproj
   ```

### Worktrees with `xcgen`

- **Install hooks once:** `xcgen install-hooks` sets up a post-checkout hook so each branch/worktree gets its own `.packages` symlink.
- **Create a new worktree + branch with deps copied:** from the root worktree run `xcgen worktree add ../HG-feature feature/my-feature --from main`. Omit `--from` to base on the current branch. **Do not use** `--skip-dependencies-copy` while vendor changes are in-flight (it falls back to a fetch-based bootstrap).
- **Initialize the new worktree:** dependencies should already be copied. Inside the new folder run `xcgen TundraClans.xcodeprojless` to generate the project.
- **Resync manually if needed:** run `xcgen worktree post-checkout` in a worktree if the hook did not run (e.g., after manual branch switches).

---

## Architecture

### Two-Layer Design

#### 1. Core Engine (`Modules/HunterGatherersCore/`)

A standalone, pure Swift module containing all game logic. Strictly decoupled from `UIKit`/`SwiftUI`.

**`HunterGatherersCore` target:**

| Subdirectory | Contents |
|--------------|----------|
| `Models/` | `Tile`, `Feature`, `Player`, `TileDefinition`, `BoardState` |
| `Topology/` | `TopologyManager` (Union-Find for feature connectivity) |
| `Logic/` | `PlacementValidator`, `FeatureScorer`, `FinalScorer` (Visitor pattern) |

**`HunterGatherersGameLoop` target:**

| Subdirectory | Contents |
|--------------|----------|
| `State/` | `GameState` (central source of truth) |
| `Sagas/` | `GameLoopSaga` (orchestrates game flow) |
| `Actions/` | `GameAction`, `GameEffect` |

#### 2. Application Layer (`HunterGatherers-iOS/`)

The composition root and UI layer.

| Subdirectory | Purpose |
|--------------|---------|
| `EntryPoint/` | Bootstraps Relux store and DI container |
| `UI/` | SwiftUI views; game board uses Canvas/DrawRect for infinite grid performance |

### Key Patterns

- **State mutations** go through Relux Actions/Reducers only; never mutate models in Views.
- **Side effects** live in Sagas, not Reducers (pure functions).
- UI dispatches actions to Core; never calculates scores or validates moves directly.
- Favor value semantics and pure reducers/sagas (Relux UDF).

### SwiftUI View Decomposition

To minimize SwiftUI attribute graph invalidation and maintain clean separation between state management and presentation, we follow these principles:

#### Container/View Separation (ReluxUI)

- **Containers** (`Relux.UI.Container`): Bridge between Relux and UI layer
  - Access `@EnvironmentObject` for state and relays
  - **All Relux action dispatching MUST be defined here** - never in views
  - Extract and transform data for child views
  - Pass actions as callbacks to views
- **Views**: Pure presentation components
  - Know nothing about Relux, environment objects, or state management
  - **NEVER dispatch Relux actions directly** - only call callbacks
  - Receive only primitive data and callbacks
  - Fully testable in isolation without mocking Relux

#### Atomic Data Dependencies

- Pass only the specific values a view needs, not parent objects or state containers
- If a view needs `player.name`, pass `name: String`, not `player: Player`
- This prevents view invalidation when unrelated properties change

#### Struct Views Only

- Define all views as `struct` types, never as computed properties or functions
- Computed properties (`var headerView: some View`) re-evaluate on every parent invalidation
- Separate structs create identity boundaries in the attribute graph

#### Hierarchical Namespacing

- Nest child view structs within parent extensions for clear ownership
- Example: `UI.GameBoard.PlayerSetupView.HeaderSection`

#### Callbacks Over Bindings

- For actions: pass callbacks that dispatch Relux actions
- For editing: use local `@State` + dispatch on commit/blur
- Bindings couple child to parent's exact storage shape

**Example Structure:**

```swift
// Container: Knows about Relux, extracts data, dispatches actions
extension UI.GameBoard {
    struct Container: Relux.UI.Container {
        @EnvironmentObject private var state: GameBoardState
        @EnvironmentObject private var orientationRelay: OrientationRelay

        var body: some View {
            GameView(
                phase: state.phase,
                orientation: orientationRelay.value.orientation,
                onStart: startGame
            )
        }

        private func startGame() {
            Task { await actions { GameEffect.start } }
        }
    }
}

// View: Pure presentation, no Relux knowledge
extension UI.GameBoard {
    struct GameView: View {
        let phase: GamePhase
        let orientation: DeviceOrientation
        let onStart: () -> Void

        var body: some View {
            VStack {
                HeaderSection(orientation: orientation)
                FooterSection(onStart: onStart)
            }
        }
    }
}

// Child views: Atomic data only, nested in parent namespace
extension UI.GameBoard.GameView {
    struct HeaderSection: View {
        let orientation: DeviceOrientation
        var body: some View { Text("Orientation: \(orientation.rawValue)") }
    }

    struct FooterSection: View {
        let onStart: () -> Void
        var body: some View { Button("Start", action: onStart) }
    }
}
```

---

## Key Files

| File | Purpose |
|------|---------|
| `Modules/HunterGatherersCore/GameLoopSources/.../State/GameState.swift` | Central source of truth |
| `Modules/HunterGatherersCore/Sources/.../Topology/TopologyManager.swift` | Core logic for connecting board features |
| `HunterGatherers-iOS/App/EntryPoint/HunterGatherers+AppReluxContainer.swift` | Main DI and Store configuration |
| `TundraClans.xcodeprojless` | XcodeGen configuration in JSON format |
| `Specs/tile_db.json` | Authoritative tile data (95 tiles: 1 start, 78 regular, 16 menhir) |

---

## Domain Rules

### Topology (Lakes & Rivers)

We enforce strict adherence to *Hunters & Gatherers* rules regarding topological connectivity:

- **Meeples (Fishermen):** Blocked by lakes. River segments entering a lake are **distinct features** with unique `FeatureID`s. A fisherman on the North arm *cannot* move to the South arm.
- **Huts:** Score the entire connected river system. River segments entering a lake share the same **`systemID`** (UUID).

**Testing Pattern:**
Tests verifying lake topology must assert **both** properties:

```swift
// Given a 3-way lake tile connected to a river:
#expect(riverFeatures.count == 3) // Distinct IDs (Meeple rule)

let systemIDs = Set(riverFeatures.compactMap { $0.systemID })
#expect(systemIDs.count == 1)     // Shared System (Hut rule)
```

### Asset Locality

To prevent bugs where assets (Deer, Fish) are duplicated across disconnected features on the same tile (e.g., a "Split Grassland" tile), assets are strictly scoped to **Tile Connections**, not the Tile Definition root.

- **Data Structure:** `TileConnection` struct contains `assets: TileAssets`.
- **Topology Manager:** When creating a feature, it extracts assets *only* from the specific connection being processed.
- **Verification:** Regression tests must confirm that `totalAnimals` matches the visual representation (e.g., 1 Deer on North, 0 on South = 1 Total, not 2).

---

## Testing

The project uses the **Swift Testing** framework (macros like `@Suite`, `@Test`, `#expect`, `#require`). Prefer these over XCTest APIs.

### Test Target Types

| Target | Type | Location | Purpose |
|--------|------|----------|---------|
| `HunterGatherersCoreTests` | Package (hostless) | `Modules/HunterGatherersCore/Tests/` | Core logic: topology, scoring, tile validation |
| `HunterGatherersGameLoopTests` | Package (hostless) | `Modules/HunterGatherersCore/GameLoopTests/` | Game state, saga actions, Relux integration |
| `app-ios-tests` | Hosted | `HunterGatherers-iOS/Tests/` | App-specific logic requiring `@testable import TundraClans` |

**Hostless vs Hosted:**

- **Hostless tests** run without launching the app. Use for pure logic in Swift Packages.
- **Hosted tests** run inside the app process via `TEST_HOST`/`BUNDLE_LOADER`. Use when tests need access to internal app types via `@testable import`.

### Test Naming Conventions

- Name suites after behavior (e.g., `FeatureScorerTests`).
- Name test methods as readable sentences (e.g., `scoresClosedForest`).

### LayoutHarness

Use `LayoutHarness` helpers to build deterministic board states for testing specific scenarios (e.g., scoring a closed forest). Prefer fixtures over ad-hoc JSON edits.

### Isolated State Management (Relux)

By default, `Relux` uses a singleton pattern (`Relux.shared`) which causes race conditions and state pollution when running parallel unit tests. To fix this, we use **Dependency Injection** and **Factory Patterns** in our tests.

- **Factory Pattern:** Tests must create a fresh, isolated `Relux` instance using a helper function (e.g., `makeRelux()`).
- **Configuration:** The `Relux` initializer accepts `bindToShared: Bool`. Tests must pass `false` to prevent overwriting the global singleton.
- **Dispatcher Injection:** Sagas (like `GameLoopSaga`) must accept an injected `Dispatcher`. Tests must manually inject the isolated dispatcher from their local `Relux` instance into the Saga under test.
- **Action Dispatch:** Tests must dispatch actions via `relux.dispatcher.actions { ... }` instead of the global `actions { ... }` helper.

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

### Running Tests

**Xcode:**

1. Select `app-ios` scheme
2. Product → Test (Cmd+U)

All tests from the test plan run together.

**CLI:**

```bash
# Build only (quiet mode - shows only warnings/errors)
xcodebuild build \
  -project TundraClans.xcodeproj \
  -scheme app-ios \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | xcbeautify --quiet

# Run all tests via test plan
xcodebuild test \
  -project TundraClans.xcodeproj \
  -scheme app-ios \
  -testPlan TundraClans \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | xcbeautify

# Run package tests directly (faster, no simulator)
cd Modules/HunterGatherersCore && swift test
```

**Note:** Use `xcbeautify --quiet` for builds to minimize output (only warnings/errors). For tests, use regular `xcbeautify` to see test names and results.

### Adding a New Swift Package Module

When creating a new Swift Package with tests:

1. **Create the package** in `Modules/YourPackage/` with test targets in `Package.swift`

2. **Add to project manifest** (`TundraClans.xcodeprojless`):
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

4. **Add tests to test plan** (`TundraClans.xctestplan`):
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
   xcodegen generate --spec TundraClans.xcodeprojless
   ```

### Adding a New Hosted Test Target

When tests need `@testable import` access to app internals:

1. **Create test directory:** `HunterGatherers-iOS/YourTests/`

2. **Add target to manifest** (`TundraClans.xcodeprojless`):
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
         "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/$(HOST_PRODUCT_MODULE_NAME).app/$(HOST_PRODUCT_MODULE_NAME)",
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

4. **Add to test plan** (`TundraClans.xctestplan`):
   ```json
   {
     "target": {
       "containerPath": "container:TundraClans.xcodeproj",
       "identifier": "your-tests",
       "name": "your-tests"
     }
   }
   ```

   **Note:** The `identifier` may need to be the BlueprintIdentifier from the generated scheme. Open Xcode, add the test to the test plan via UI, then check the file for the correct identifier.

5. **Regenerate project:**
   ```bash
   xcodegen generate --spec TundraClans.xcodeprojless
   ```

---

## Debugging & Visualization

### Debug Overlay

The `GameBoardView` includes a debug overlay that renders topology information directly on the tiles.

- **Feature Badges (`F#`):** Show the Feature ID assigned by the Topology Manager.
- **Status Dots:** Red dots indicate open connections; Green dots indicate closed/connected edges.

**Positioning Strategy:**

| Element | Positioning Method | Rationale |
|---------|-------------------|-----------|
| Debug Badges | **Geometric Center** of the connection's slots (via `fallbackVisualAnchor`) | Intentionally **ignores** JSON `visual_anchors`. Ensures the badge reflects the *code's* understanding of the topology, revealing mismatches between logic and assets. |
| Meeple Placement/Occupants | **JSON `visual_anchors`** if available | Allows artists to manually position "clickable" spots and meeples for visual polish. |

**Anchor Sources (Code Pointers):**
- Interactive meeple/hut menus: prefers `tile.definition.visualAnchors?.features` (from `Specs/tile_db.json`) and falls back to `GameBoardLogic.fallbackVisualAnchor(for:)` per `TileConnection`.
  - Menu code: `HunterGatherers-iOS/App/UI/GameBoard/Subviews/MeepleActionMenusOverlay.swift`
- Debug feature badges: always use `GameBoardLogic.fallbackVisualAnchor(for:)` (ignore JSON anchors on purpose).
  - Badge generation: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardLogic.swift` (`debugFeatureVMs`, `fallbackVisualAnchor`)
  - Badge rendering: `HunterGatherers-iOS/App/UI/GameBoard/GameBoardDebugRenderer.swift`

**Coordinate Space & Rotation:**
- `VisualAnchor.x`/`.y` are normalized within the tile rect (`x: 0 = left, 1 = right`, `y: 0 = top, 1 = bottom`).
- Anchors are authored in the unrotated tile orientation and then rotated around the tile center with `GameBoardLogic.rotatedAnchorPoint(for:in:rotation:)`.

### Multiplayer Rotation Preview Rules

- Temporary illegal committed-tile rotation previews are **local-only UI state**. They must not be submitted as multiplayer commands or persisted into authoritative game-loop state.
- During committed-tile rotation sync in multiplayer, the UI may suppress anchor menus until authoritative board rotation catches up, but rotate controls must remain enabled while a temporary illegal preview is shown so players can rotate back to a legal state.

---

## Coding Style & Naming Conventions

- Swift 6, 4-space indent (see `TundraClans.xcodeprojless`), line length ≈ 120.
- Follow Swift API Design Guidelines: PascalCase types, lowerCamelCase members, verbs for functions.
- Favor value semantics and pure reducers/sagas (Relux UDF). Keep side effects inside actions/sagas, not reducers.
- `@MainActor` for UI/state-touching async code.
- Keep demo/bootstrap logic async-safe and `@MainActor` when touching UI or app state.

---

## Development Workflow

- **Do not edit the `.xcodeproj` manually.** Any changes to file structure or build settings should be made in `TundraClans.xcodeprojless` (or by adding files to the Swift Packages in `Modules/`), followed by regeneration.
- **Core Logic vs. UI:** Strictly separate game logic from UI.
  - Logic goes in `Modules/HunterGatherersCore`.
  - UI goes in `HunterGatherers-iOS/UI`.
  - The UI should only dispatch Relux actions; it should never calculate scores or validate moves directly.
- **Data Consistency:** The `Specs/tile_db.json` file is the source of truth for tile data. Keep counts at 95 tiles (1 start, 78 regular, 16 menhir). If you modify it, ensure you run tile validation tests.
- **Dependencies:** During the vendor-checkout period, do **not** use the `fetch` subcommand. Copy/update the appropriate `.packages-*` directory (or merge upstream changes first), then update `TundraClans.xcodeprojless` accordingly.
- **New Modules:** Add them under `Modules/` and wire them through `TundraClans.xcodeprojless` so `xcgen` can generate schemes.

---

## Version Control & Commit Conventions

We follow the **Standard Imperative Git Style**. This ensures the project history reads like a distinct changelog and matches the built-in conventions of Git tools.

### The Imperative Mood

The subject line (first line) must be phrased as a command. To verify the format, the message must grammatically complete the sentence:

> "If applied, this commit will **[Your Subject Line]**"

| Example | Status |
|---------|--------|
| `Refactor topology manager to support dual-layer rivers` | ✅ Good |
| `Refactored topology manager` | ❌ Bad (Past tense) |
| `Refactoring topology manager` | ❌ Bad (Continuous/Progressive) |

### Message Structure

To ensure readability in both CLI (`git log --oneline`) and GUI clients, strict separation between the summary and details is required.

- **Subject (Line 1):** Concise summary, under 50 characters ideal (max 72). No trailing period.
- **Blank Line (Line 2):** Mandatory. Separates header from body.
- **Body (Line 3+):** Detailed explanation. Focus on **why** the change was made, not just *how* (the code shows *how*). Wrap text at approx. 72 characters.

### Commit Style

Commit style mirrors history: short (≤72 chars), imperative, single-focus messages (e.g., "Add tests for river scoring").

- **Grouping:** Group related edits per commit; do not bundle unrelated content updates.
- **Content Rule:** Commit messages must **only** describe the work done. Do not include authorship references, co-authorship references, tool attribution, or any other information unrelated to the actual changes.

### Pull Request Guidelines

PRs should include:

- Concise summary
- Linked issue/ticket
- Screenshots for UI changes
- The exact test command/output used

### What NOT to Commit

- Anything unrelated to work done such as authorship, credentials of authors, etc.
- Generated artifacts (`.build/`, `.packages/`, derived data, regenerated `.xcodeproj`)
- Secrets in plist/entitlement files; use user-specific xcconfig overrides instead

---

## Agentic Workflow

When tasks are performed by an AI Agent:

### 0. Project generation must succeed

Before presenting work (complete or partial) and before committing, run:
```bash
xcgen TundraClans.xcodeprojless
```
If this command fails, do not present or submit the work until it passes.

Strict dependency rule:
- Never run `xcgen`’s `fetch` subcommand.
- When creating a worktree, use `xcgen worktree add ...` with dependency copying enabled (do not use `--skip-dependencies-copy`).
- If `.packages` looks out of sync after a checkout, run `xcgen worktree post-checkout` to relink it.

### 1. Propose Command

Upon completing a coding task, the agent must generate a **ready-to-paste** `git commit` command string in the output. Use multiple `-m` flags to separate the subject from the body.

**Example:**
```bash
git commit -m "Fix hut placement validation logic" -m "Ensure the validation logic selects the specific anchor type (Hut vs Meeple) when a feature supports multiple piece types, preventing false negative 'Invalid hut anchor' errors."
```

### 2. Message Body Is Mandatory

Always include a body. Never use a single `-m` with only the subject; add at least one `-m` body that states the **why**.

### 3. Explicit Execution

The agent must **never** execute the `git commit` command automatically. Commits happen only when explicitly requested by the user.

### 4. Before PRs

Run the full `xcodebuild` command; include the simulator/device target used.

### 5. Minimize `xcodebuild` output

Use `xcbeautify --quiet` for builds to reduce token usage. This shows only warnings, errors, and the final status:

```bash
# Build (quiet - minimal output)
xcodebuild build \
  -project TundraClans.xcodeproj \
  -scheme app-ios \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | xcbeautify --quiet

# Tests (regular - shows test names/results)
xcodebuild test \
  -project TundraClans.xcodeproj \
  -scheme app-ios \
  -testPlan TundraClans \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  2>&1 | xcbeautify
```

**Important:** Always include `2>&1` before the pipe to capture stderr. Avoid complex shell variable assignments (e.g., `log=/tmp/x.log; cmd | tee "$log"`) as they behave inconsistently across shells.

### 6. Task Status Management

The agent must not move task files (e.g., from `InProgress/` to `Done/`) until **after** the human developer has explicitly approved the implementation or requested the commit.

---

## Configuration & Safety Notes

- Changing `Specs/tile_db.json` affects scoring; re-run tile validation tests after edits.
- The `.xcodeproj` is **generated** and not committed. Always regenerate after changing `TundraClans.xcodeprojless`.
- Avoid manual edits to the generated `.xcodeproj`; regenerate instead.

## Specs Tooling: Converting Tiles YAML → JSON

Use the helper script to regenerate the JSON database from YAML specs.

1) From repo root: `cd Specs/Tiles`
2) Create venv if missing: `python3 -m venv .venv`
3) Activate: `source .venv/bin/activate`
4) Install deps (once): `pip install pyyaml`
5) Convert: `python3 yml2json.py` (writes `../tile_db_new.json`)
6) Deactivate: `deactivate`

Always rerun conversion after editing YAML tile specs, and commit the resulting `tile_db_new.json` together with the source changes.
