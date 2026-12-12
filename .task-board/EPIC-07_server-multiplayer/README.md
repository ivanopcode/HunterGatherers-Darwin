> **Superseded — do not edit.** This epic now lives on the remote board as `EPIC-260907-280q6h`
> (`server-multiplayer`). The board runs in remote mode against `board.relux.works`, which does not
> read or write these files, so edits here are invisible to `task-board` and to everyone
> else. Read and update it with `task-board q 'get(EPIC-260907-280q6h)'` and `task-board m`.
> Kept only as the historical record of how this epic was planned.

# Server-backed Multiplayer (SharePlay-compatible relay)

## Description
A second, non-SharePlay multiplayer transport: a WebSocket relay to a self-hosted server, as a
first-class "Play Online" option. Wired into iOS + macOS now, structured so a future Windows port
reuses it unchanged. Backward-compatible with the SharePlay wire protocol.

## Design
The server is a DUMB relay of OPAQUE payloads + membership (mirrors GroupSession) — zero game
logic/authority. It routes `RelayFrame{targets:[PeerID]?, payload:Data(=encoded MultiplayerEnvelope)}`
and never decodes game envelopes. All authority stays in `MultiplayerEngine`, so SharePlay and the
relay share everything above the transport → compat is automatic.

## Acceptance Criteria
- Two app instances join the deployed server by room code and play a full match iOS↔macOS.
- The MultiplayerEngine test suite passes against RelayTransport (in-memory relay) — identical to SharePlay.
- CI→GHCR→Coolify auto-deploys; `wss://tundra-mp.<domain>/ws` connects, `/health` returns 200.
- No Apple-only frameworks in RelayProtocol + MultiplayerRelay (Windows-ready; grep-clean).
- Both app targets green; iOS not regressed.
