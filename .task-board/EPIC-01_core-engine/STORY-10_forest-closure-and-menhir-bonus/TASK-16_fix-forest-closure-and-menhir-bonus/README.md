# Fix forest closure + menhir bonus triggers

## Description
Draft: провести ресерч закрытия лесов + критичный баг бонусного хода.

Symptoms reported:
- Forests sometimes get treated as “closed” even when visually they are still open (missing 1+ tiles). After this premature closure, it can still be possible to place forest tiles into the supposedly-closed gap.
- Menhir bonus turns sometimes trigger from unrelated placements (e.g. river curve), can happen multiple times in a row for multiple players, and sometimes do not trigger when the forest is finally actually closed.

Hypothesis to validate:
- Closure detection is derived from `Feature.openConnectors == 0` (topology) and is likely incorrect in some edge cases.
- Bonus triggering is currently based on scanning closed-but-not-scored features; a closed menhir forest with no scoring outcome may repeatedly re-trigger bonus if it is never marked as “handled”.

Goal: produce a deterministic reproduction (tests), identify the root cause(s), and fix both closure detection and bonus-trigger semantics.

## Scope
- Topology/closure correctness: `Modules/HunterGatherersCore/Sources` (TopologyManager + feature openConnectors computation)
- Turn scoring + bonus triggering: `Modules/HunterGatherersCore/GameLoopSources/HunterGatherersGameLoop/Sagas/GameLoopSaga.swift` (`pendingClosedFeatures`, `scorePendingFeatures`, `handleMenhirBonus`)
- Regression tests:
  - Core engine tests: `Modules/HunterGatherersCore/Tests`
  - Game loop tests (if bonus logic lives there): `Modules/HunterGatherersCore/GameLoopTests`

Out of scope: art/spec changes unless a tile definition is proven wrong (prefer code fix + tests).

## Acceptance Criteria
- Add at least one deterministic regression test that fails on current main and reproduces premature forest closure (using LayoutHarness/fixtures where possible).
- Add a deterministic regression test that proves menhir bonus does not trigger from unrelated placements and does not repeat across turns due to already-closed forests.
- Implement a fix so forest closure detection matches the true topology (no false “openConnectors == 0” for still-open forests).
- Implement a fix so menhir bonus triggers exactly once per eligible menhir-forest closure event (even if no scoring outcome exists) and is never re-triggered by later turns.
- `cd Modules/HunterGatherersCore && swift test` passes.
