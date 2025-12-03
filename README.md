# Hunters & Gatherers

![Platform](https://img.shields.io/badge/Platform-iOS_15_%7C_macOS_12-blue)
![Language](https://img.shields.io/badge/Swift-6.0-orange)
![Architecture](https://img.shields.io/badge/Architecture-Relux_UDF-green)
![Build System](https://img.shields.io/badge/Build-xcgen-lightgrey)

This repository contains the source code for the digital adaptation of **Carcassonne: Hunters & Gatherers (2020 Edition)**. The project is architected as a scalable, modular iOS/macOS application using **Unidirectional Data Flow (UDF)** via [Darwin Relux](https://github.com/ivalx1s/darwin-relux).

## 📦 Tile Deck Counts (spec)
- Total tiles: **95**
- Split: **1 Start**, **78 Regular**, **16 Menhir**
- If `Specs/tile_db.json` deviates from these counts, the app will still launch but bootstrap will log a warning so you can correct the data before release.

## 🚀 Getting Started

This project uses a custom toolchain based on **XcodeGen** and a helper utility **`xcgen`** to manage local package dependencies and project generation. The `.xcodeproj` file is **not** committed to version control.

### Prerequisites
1.  **Xcode 15+** (Swift 6 support required).
2.  **Homebrew** (to install Mint).
    ```bash
    brew install mint
    ```

### Installation & Bootstrap

1.  **Install Tooling:**
    Use Mint to install `xcodegen` and the custom `xcgen` helper defined in the `Mintfile`.
    ```bash
    mint bootstrap --link
    ```

2.  **Setup Hooks:**
    Install git hooks to manage dependency linkage across branches/worktrees.
    ```bash
    xcgen install-hooks
    ```

3.  **Fetch Dependencies:**
    Recursively fetch SwiftPM dependencies into the local `.packages` directory and checkout exact tags.
    ```bash
    xcgen fetch HunterGatherers.xcodeprojless
    ```
    *This ensures you are working against local, editable clones of all vendor libraries, enabling efficient spm based development.*

4.  **Generate Project:**
    Generate the Xcode project linking specifically to the local `.packages`.
    ```bash
    xcgen HunterGatherers.xcodeprojless
    ```

5.  **Open Project:**
    ```bash
    open HunterGatherers.xcodeproj
    ```

---

## 🧪 Testing

Tests live in the `Modules/HunterGatherersCore` Swift package: `Tests/` covers the core engine target, and `GameLoopTests/` covers the game loop saga target. The `app-ios` scheme uses the shared plan `Modules/HunterGatherersCore/HunterGatherersCoreTests.xctestplan` (linked in `HunterGatherers.xcodeprojless` under `schemes.app-ios.test.testPlans`). Run the whole suite headlessly with:
```bash
xcodebuild test -scheme app-ios -testPlan HunterGatherersCoreTests -destination 'platform=iOS Simulator,name=iPhone 17' | xcbeautify
```

---

## 📂 Project Structure

(Initial draft, not set in stone)

The codebase is organized into strict modules. External dependencies live in `.packages/` (git-ignored), while internal logic lives in `Modules/` where local spm packages reside (and connecred to main project through xcodegen `HunterGatherers.xcodeprojless` manifest).

```text
CarcassonneHG/
├── project.yml                  # Main Project Spec
├── Mintfile                     # Tooling versions (xcodegen, xcgen)
├── .packages/                   # [Generated] Vendor Source Code (Relux, IoC, etc.)
├── Modules/                     # Internal Domain Packages (Monorepo)
│   ├── Core/                    # Game Engine & Logic
│   │   ├── Models/              # Tile, Feature, Player
│   │   ├── Logic/               # Topology, Scoring
│   │   └── State/               # Relux BusinessState
│   └── UI/                      # Design System & Views
│       ├── GameBoard/           # Canvas Renderer
│       └── Navigation/          # Router Configurations
├── App/                         # Composition Root
│   └── Sources/
│       ├── App.swift            # Entry Point
│       └── DI/                  # Dependency Injection Registry
├── Specs/
│   └── tile_db.json             # Static Data (95 Tiles)
└── Assets/                      # Vector PDF Assets
```

---

## 🏗 Architecture & Tech Stack

We utilize the **Darwin Relux** ecosystem to ensure thread-safe, deterministic state management.

| Component | Library | Purpose |
| :--- | :--- | :--- |
| **State Management** | `DarwinRelux` | Core UDF architecture (Store, Sagas, Reducers). |
| **UI Bindings** | `SwiftUIRelux` | Connecting SwiftUI Views to Relux State. |
| **Navigation** | `ReluxRouter` | Routing Logic (Menu $\to$ Game $\to$ Results). |
| **Dependency Injection** | `SwiftIoC` | Asynchronous service resolution. |
| **Data Structures** | `SwiftCollections` | `OrderedDictionary` for deterministic game state. |

## 📚 Documentation Reference

For deep dives into specific systems, refer to the internal documentation:

1.  **System Design Document (SDD v2.3):** Mechanics, Rules, and Data Models.
2.  **Technical Architecture Document (TAD v2.2):** Algorithms and Abstract Patterns.
3.  **Technical Stack Document (TSD):** Concrete Swift implementation details.
4.  **UI/UX Specification (v4.1):** Rendering pipeline, Coordinate systems, and Input handling.
