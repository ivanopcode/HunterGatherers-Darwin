# Module Layout Audit

_Date: 2025-11-19_

## Current Repository Layout
- `HunterGatherers-iOS/App`: SwiftUI application target (entry point, IoC registry, configs).
- `HunterGatherers-iOS/App/UI`: Navigation utilities plus new `GameBoard` skeleton (hybrid Relux state + Canvas renderer).
- `HunterGatherers-iOS/App/ModulesSeams`: Module seams to connect modules with adapters.
- `HunterGatherers-iOS/Tests`: Empty placeholder suite.
- `HunterGatherers-iOS/App Extensions`: Empty notification/share/widget shells.
- `Modules/HunterGatherersCore`: Reusable package hosting engine models/services and the Relux-based `HunterGatherersGameLoop` target.
- `Specs/`: Holds `tile_db.schema.json` (JSON schema for tiles); data file still pending.

## Target Layout (from implementation plan)
```
Modules/
├── HunterGatherersCore/ # Engine + data model (SPM target)
├── HunterGatherersUI/   # Shared UI systems / view models
└── ...
App/
├── Sources             # Composition root / feature wiring
└── Assets              # Vector PDFs
Specs/
└── tile_db.json / schema
Docs/
└── architecture + gameplay references
```

## Naming Convention
- All reusable SPM packages live under `Modules/` and use the prefix `HunterGatherers` (e.g., `HunterGatherersCore`, `HunterGatherersUI`).
- Products/targets inside those packages share the same prefix so Xcode schemes stay grouped (e.g., `HunterGatherersCore` product + `HunterGatherersCoreTests`).
- Application-facing seams stay under `HunterGatherers-iOS/App/ModulesSeams` when bridging external dependencies.

## Gap Analysis
1. **Core/Engine Modules** – core models, scoring, topology, and the turn saga now live in `HunterGatherersCore`; remaining work includes meeple actions, menhir bonuses, and end-game scoring.
2. **UI Layer** – Skeleton `GameBoard` view/state renders board snapshots, but needs production assets, gesture polish, and HUD wiring for real gameplay.
3. **Specs/Data** – schema exists, but the actual `tile_db.json` plus a loader/validator service remain outstanding.
4. **Documentation** – continue updating as UI modules and data loaders mature.

## Next Actions
1. Expand the game loop with meeple placement, scoring cleanup, and final scoring flows.
2. Provide `Specs/tile_db.json` plus CI validation wired into Core's loader service.
3. Evolve the `GameBoard` UI into production mode (asset renderer, real tile data, interaction affordances) and extract reusable components into a `HunterGatherersUI` package.
