# Phase 4 — Online multiplayer end-to-end

## Description
Wire the Online lobby (create/join room code, ready/start/leave) through the same `MultiplayerSaga`
effects onto `RelayTransport`, using the Windows WebSocket backend verified in Phase 0 and the
`%LOCALAPPDATA%` ClientID store. SharePlay stays out of the Windows graph.

## Acceptance Criteria
- A Windows instance and an iOS/macOS instance join the same room and play a full match over the deployed relay.
- ClientID persisted machine-local (`%LOCALAPPDATA%\TundraClans\client-id`), atomic, validated/regenerated.
- SharePlay absent from the Windows graph; the relay is the only online transport.
