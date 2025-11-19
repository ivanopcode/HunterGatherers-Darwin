# Module Layout Audit

_Date: 2025-11-19_

## Current Repository Layout
- `HunterGatherers-iOS/App`: SwiftUI application target (entry point, IoC registry, configs).
- `HunterGatherers-iOS/App/UI`: Placeholder navigation utilities; no feature modules yet.
- `HunterGatherers-iOS/App/ModulesSeams`: Module seams to connect modules with adapters.
- `HunterGatherers-iOS/Tests`: Empty placeholder suite.
- `HunterGatherers-iOS/App Extensions`: Empty notification/share/widget shells.
- `Modules/HunterGatherersCore`: First reusable SPM package (engine models/services).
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
1. **Core/Engine Modules** – baseline package now exists, but content is limited to models/services; logic, reducers, and sagas still pending.
2. **UI Shared Modules** – not started; need `Modules/HunterGatherersUI` for shared view state/rendering utilities.
3. **Specs** – schema is in place, but actual `tile_db.json` + validation tooling still missing.
4. **Documentation** – this file now captures structure plus naming rules; keep updating as new modules land.

## Next Actions
1. Flesh out `Modules/HunterGatherersCore` with placement/topology logic and unit tests (Milestone A continuation).
2. Provide `Specs/tile_db.json` plus CI validation wired into Core's loader service.
3. Introduce `Modules/HunterGatherersUI` and update IoC once Core exposes states/sagas.
