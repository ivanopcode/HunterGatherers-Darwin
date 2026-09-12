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
covering every tile definition ID in `Specs/tile_db_new.json` (97 today).

| Skin | Namespace | Look |
| --- | --- | --- |
| `Living Ink` | `TILES_ILLUSTRATED` | Muted woodcut illustration |
| `Woodcut` (default) | `TILES_RASTER` | The same illustrated art, pre-rendered to PNG at 384/768/1152 pixels |
| `Scout Marks` | `TILES_DEBUG_SVG1` | Flat diagram with edge-slot labels; useful for topology debugging |

Players switch skins in the in-game debug panel (`Tile Art`); the choice persists via
`GameBoardPreferenceKey.tileSkin`. `TileSkin` (`HunterGatherers-iOS/App/UI/GameBoard/TileSkin.swift`)
owns the namespace mapping, and `GameBoardView` is the single render site that consumes it.

Rendering modes are `Trail Map` (skeleton) and `Living Lands` (artwork). Tile sets are
`Ancient Trails` (legacy database) and `New Horizons` (current database). Menu names are
separate from persisted identifiers, so existing preferences remain readable.

### Raster comparison and asset tools

To compare scrolling on the same board, open the debug panel, select `Living Lands`, and switch
`Tile Art` between `Living Ink` (SVG) and `Woodcut` (PNG). Woodcut is the default for new or
missing preferences; an explicitly saved artwork choice is preserved.
Raster rendering selects a discrete resolution using tile size, zoom, and display scale; the
maximum 1152-pixel level covers 4x zoom on a 3x screen. SVGs remain the authoring source.

After changing illustrated SVGs, regenerate and include the resulting raster assets:

```bash
# Requires rsvg-convert; install if missing: brew install librsvg
python3 .scripts/assets/rasterize_tiles.py
xcgen TundraClans.xcodeprojless
```

The generator uses Python 3 and `rsvg-convert` (generated with librsvg 2.62.3). Output goes to
`HunterGatherers-iOS/App/Assets/Assets.xcassets/TILES_RASTER`; temporary conversion files go to
`.temp/rasterize-tiles/`. The existing SVG import tool is documented below.
`TileSkinTests` checks database coverage and the decoded pixel dimensions of all three levels.

This experiment uses the system image cache. Initial PNG decoding/upload and memory pressure
can still cause hitches; it does not add asynchronous prewarming or a memory-budgeted cache.
Compare first-use and warmed scrolling on a physical device before drawing performance conclusions.
All 97 images decoded as RGBA at 384 pixels would occupy about 55 MiB; at 1152 pixels about
491 MiB, excluding other levels and rendering overhead. High-resolution assets are selected only
for enlarged tiles, but system cache residency must still be measured after zooming/panning.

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
