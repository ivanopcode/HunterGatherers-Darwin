# Game Loop

## Description
Relux-driven game flow (state, actions, sagas) in Modules/HunterGatherersCore/GameLoopSources.

## Scope
Maintain and evolve Relux integration in Modules/HunterGatherersCore/GameLoopSources (GameState, Actions/Effects, Sagas) that orchestrates game phases and dispatches side effects. Excludes UI composition and rendering.

## Acceptance Criteria
- HunterGatherersGameLoop builds and integrates with HunterGatherersCore
- Hostless game-loop tests pass (`cd Modules/HunterGatherersCore && swift test`)
- New game-flow behavior is covered by saga/state unit tests
