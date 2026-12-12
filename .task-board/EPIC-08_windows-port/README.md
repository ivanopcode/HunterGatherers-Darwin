> **Superseded — do not edit.** This epic now lives on the remote board as `EPIC-260907-3j8va5`
> (`windows-port`). The board runs in remote mode against `board.relux.works`, which does not
> read or write these files, so edits here are invisible to `task-board` and to everyone
> else. Read and update it with `task-board q 'get(EPIC-260907-3j8va5)'` and `task-board m`.
> Kept only as the historical record of how this epic was planned.

# Windows Port (native desktop, relay multiplayer)

## Description
Port Tundra Clans to a native Windows desktop app built with SwiftPM (no Xcode/xcgen). Reuse the
pure-Swift core (engine, game loop, MultiplayerAPI, RelayProtocol, Relux) across all three
platforms; re-platform only the SwiftUI shell + a few Apple-only backends. Online is relay-only
(SharePlay is Apple-only, excluded). Spec: `Docs/10_HunterGatherers_Darwin_Windows_Port_Specification.md`.

## Design
DDD/UDF dividend: game logic, state machine, and multiplayer authority read as free of
SwiftUI/Combine and are portability *candidates* (not yet Windows-built). The Windows surface is
the ~24-file SwiftUI UI + the `@Published` presentation-state layer + platform glue. UI via an
**SDL3 immediate-mode renderer** behind a Phase-1 go/no-go gate; state→redraw via the **§4B hybrid**
(poll authoritative `GameState`/`MultiplayerEngine` snapshots read-only; local UI state in
`WindowsLocalUIState`; writes stay Relux effects). `CryptoKit`→swift-crypto; ClientID→`%LOCALAPPDATA%`
UUID file; `ActionLog`/`DeviceOrientation` excluded for v1.

## Acceptance Criteria
- Every Tier-1 core package builds and its tests pass on a Windows runner (source-audited → Windows-runtime-tested).
- A Windows player joins a room by code and plays a full match against an iOS/macOS instance over the deployed relay.
- Native SwiftPM Windows executable; Apple builds (iOS/macOS) not regressed.
- Distribution: portable zip (CI/nightly) → MSIX for public release (Phase 5).
- No Windows overclaim: nothing marked Windows-built/tested until a runner proves it.
