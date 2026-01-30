# App & UI

## Description
iOS/macOS SwiftUI app layer: composition root, Relux containers, and game board rendering in HunterGatherers-iOS.

## Scope
Maintain and evolve the application layer under HunterGatherers-iOS (SwiftUI views, Relux containers, composition root/DI, platform-specific glue). UI must remain presentation-only and dispatch Relux actions via containers.

## Acceptance Criteria
- app-ios builds and runs with generated Xcode project\n- UI changes follow container/view separation (no Relux dispatching inside views)\n- Hosted app tests (if any) and relevant package tests pass
