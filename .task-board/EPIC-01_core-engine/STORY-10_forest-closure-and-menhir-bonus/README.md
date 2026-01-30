# Forest Closure & Menhir Bonus

## Description
Investigate and fix forest closure detection + menhir bonus turn triggers.

## Scope
- Core topology/scoring correctness for forests and menhir bonus turns.
- Likely touches TopologyManager and/or scoring visitor logic in `Modules/HunterGatherersCore/Sources` and bonus trigger semantics in `Modules/HunterGatherersCore/GameLoopSources`.

Out of scope: UI-only changes.

## Acceptance Criteria
- Forest closure detection matches the true open/closed topology.
- Menhir bonus triggers exactly once per eligible closure event.
- Regression tests cover the fixed scenarios and `cd Modules/HunterGatherersCore && swift test` passes.
