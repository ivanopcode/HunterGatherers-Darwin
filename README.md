# Hunters & Gatherers

![Platform](https://img.shields.io/badge/Platform-iOS_15_%7C_macOS_12-blue)
![Language](https://img.shields.io/badge/Swift-6.0-orange)
![Architecture](https://img.shields.io/badge/Architecture-Relux_UDF-green)
![Build System](https://img.shields.io/badge/Build-xcgen-lightgrey)

This repository contains the source code for the digital adaptation of **Carcassonne: Hunters & Gatherers (2020 Edition)**. The project is architected as a scalable, modular iOS/macOS application using **Unidirectional Data Flow (UDF)** via [Darwin Relux](https://github.com/ivalx1s/darwin-relux).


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

3.  **Dependencies (copy/manual only):**
    We currently maintain **local checkouts** of Relux-related vendor libraries under `.packages-*`. Until those changes are merged upstream, `xcgen`’s `fetch` subcommand is **prohibited** (it can overwrite local vendor state, and is currently broken).

    - **New worktrees:** always create them with dependencies **copied** (default behavior of `xcgen worktree add`; do not use `--skip-dependencies-copy`).
    - **Manual setup:** if `.packages` is missing/wrong, re-link it to the correct `.packages-*` folder for the current branch/worktree.
    - **AI agents:** use `xcgen worktree add ...` to spawn worktrees, and never use the `fetch` subcommand.

4.  **Generate Project:**
    Generate the Xcode project linking specifically to the local `.packages`.
    ```bash
    xcgen TundraClans.xcodeprojless
    ```

5.  **Open Project:**
    ```bash
    open TundraClans.xcodeproj
    ```

---

## 🧪 Testing

Tests live in the `Modules/HunterGatherersCore` Swift package: `Tests/` covers the core engine target, and `GameLoopTests/` covers the game loop saga target. The `app-ios` scheme uses the shared plan `TundraClans.xctestplan` (linked in `TundraClans.xcodeprojless`). Run the whole suite headlessly with:
```bash
xcodebuild test -scheme app-ios -testPlan TundraClans -destination 'platform=iOS Simulator,name=iPhone 17' | xcbeautify
```

---

## 🎨 Tile Skins

Tile artwork ships as interchangeable **skins**. A skin is purely cosmetic — rules, topology, and
tile definition IDs are identical across skins — so each one is an asset-catalog namespace group
holding exactly one imageset per tile definition ID in `Specs/tile_db_new.json` (97 today).

| Skin | Namespace | Look |
| --- | --- | --- |
| `Illustrated` (default) | `TILES_ILLUSTRATED` | Muted woodcut illustration |
| `Schematic` | `TILES_DEBUG_SVG1` | Flat diagram with edge-slot labels; useful for topology debugging |

Players switch skins in the in-game debug panel (`Art`); the choice persists via
`GameBoardPreferenceKey.tileSkin`. `TileSkin` (`HunterGatherers-iOS/App/UI/GameBoard/TileSkin.swift`)
owns the namespace mapping, and `GameBoardView` is the single render site that consumes it.

### Adding a skin

1. Import the SVG folder as a new namespace group — this strips the trailing `(n)` suffixes that
   browsers add to duplicate downloads, so imageset names line up with tile definition IDs:
   ```bash
   .scripts/assets/import_tile_skin.py \
     ~/Downloads/<svg-folder> \
     HunterGatherers-iOS/App/Assets/Assets.xcassets/TILES_<NAME>
   ```
2. Add a `TileSkin` case pointing at that namespace.
3. Run the suite. `TileSkinTests.skinShipsAnImageForEveryTileDefinition` fails with the exact list of
   missing tiles — a missing imageset otherwise renders as a blank tile with no error at runtime.

---

## 📂 Project Structure

The codebase is organized into strict modules. External dependencies live in `.packages/` (git-ignored), while internal logic lives in `Modules/` where local spm packages reside (and connected to main project through xcodegen `TundraClans.xcodeprojless` manifest).

```text
HunterGatherers-Darwin/
├── TundraClans.xcodeprojless    # Main Project Spec (JSON format)
├── Mintfile                     # Tooling versions (xcodegen, xcgen)
├── PROJECT_GUIDE.md             # Comprehensive Developer Guide (Human & AI)
├── .packages/                   # [Generated] Vendor Source Code (Relux, IoC, etc.)
├── Modules/                     # Internal Domain Packages (Monorepo)
│   ├── HunterGatherersCore/     # Game Engine & Loop
│   │   ├── Sources/             # Pure Logic (Topology, Scoring)
│   │   └── GameLoopSources/     # Relux State, Sagas, Actions
│   └── ActionLog/               # UI HUD for Logging System
├── HunterGatherers-iOS/         # Application Target
│   ├── App/                     # Composition Root (DI, Startup)
│   └── UI/                      # SwiftUI Views (GameBoard, HUD)
└── Specs/
    ├── Tiles/                   # Source of Truth (YAML definitions)
    └── tile_db.json             # Generated DB (via yml2json.py)
```

> **Developer Note:** For detailed instructions on workflow, architecture, and coding standards, strictly refer to [PROJECT_GUIDE.md](PROJECT_GUIDE.md). This file is the primary reference for both human developers and AI agents.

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

1.  **[System Design Document (SDD v2.3)](Docs/1_HunterGatherers_System_Design_Document_Mechanics_And_Logic.md):** Mechanics, Rules, and Data Models.
2.  **[Technical Architecture Document (TAD v2.2)](Docs/2_HunterGatherers_Technical_Architecture_Document_Core_Engine.md):** Algorithms and Abstract Patterns.
3.  **[Technical Stack Document (TSD)](Docs/3_HunterGatherers_Darwin_Technical_Stack_Document_Implementation_Specification.md):** Concrete Swift implementation details.
4.  **[UI/UX Specification (v4.1)](Docs/4_HunterGatherers_Darwin_UI-UX_Interaction_And_Rendering_Specification.md):** Rendering pipeline, Coordinate systems, and Input handling.
5.  **[Project Context (Context)](Docs/5_HunterGatherers_Darwin_Project_Context.md):** Project history, goals, and legacy constraints.
6.  **[Vector Art & Topology Spec](Docs/6_HunterGatherers_Vector_Art_And_Topology_Specification.md):** Detailed breakdown of asset layers and logical connectivity rules.
7.  **[Multiplayer Architecture RFC](Docs/7_HunterGatherers_Darwin_Multiplayer_Architecture_RFC.md):** SharePlay-first transport abstraction, command log sync, resync strategy.
8.  **[Manual QA Scripts](Docs/QATests):** Step-by-step real-device checks for high-risk scenarios (e.g. SharePlay reconnect/resync).
