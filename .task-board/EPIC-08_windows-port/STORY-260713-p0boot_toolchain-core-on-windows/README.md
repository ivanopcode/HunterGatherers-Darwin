# Phase 0 — Toolchain & core-on-Windows (de-risking)

## Description
Stand up the Swift 6 Windows toolchain + SwiftPM. Apply the source corrections that let the core
build off-Apple: `CryptoKit`→swift-crypto shim in `MultiplayerEngine` (one `SHA256.hash` call);
exclude `ActionLog` and `DeviceOrientation` from the Windows graph. Build every Tier-1 package on a
Windows runner and run its tests. Compile and smoke the existing `URLSessionWebSocketClient`
(FoundationNetworking) on Windows against the live relay over real `wss://` to decide whether a NIO
backend is needed at all.

## Acceptance Criteria
- Tier-1 packages (HunterGatherersCore, GameLoop, MultiplayerAPI, RelayProtocol, Relux, + MultiplayerCore post-swap) build on a Windows runner; their tests pass.
- swift-crypto swap wired (`#if canImport(CryptoKit)`) without regressing the Apple builds.
- ActionLog/DeviceOrientation excluded from the Windows target graph.
- The existing WebSocket backend compiles on Windows and syncs a `MultiplayerEngine` over live `wss://` — NIO scoped in or out on that evidence.
- Windows CI job added (core build + tests).
