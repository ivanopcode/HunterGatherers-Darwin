# Core Engine

## Description
Pure game logic (tile placement, topology, scoring) in Modules/HunterGatherersCore.

## Scope
Maintain and evolve the pure rules engine in Modules/HunterGatherersCore/Sources (models, placement validation, topology connectivity, scoring). Excludes Relux game-loop orchestration and any app/UI code.

## Acceptance Criteria
- HunterGatherersCore builds as a pure SwiftPM module (no SwiftUI/UIKit dependencies)\n- Hostless unit tests for engine logic pass (cd Modules/HunterGatherersCore && swift test)\n- Any rule/topology/scoring changes include new or updated unit tests
