# Progress — Hummingbird relay server

- Status: in_progress
- DONE: relay-server/ Swift package (Hummingbird 2 + hummingbird-websocket), executable tundra-relay-server. RelayRoom + RoomRegistry actors (game-agnostic, depend only on RelayProtocol) = the in-memory reference logic. WSS /ws?room&client -> derive RelayPeerID, join room, emit membership, forward opaque RelayFrames. GET /health -> 200. PORT env. Builds; /health smoke returns HTTP 200 OK.
- TODO: real-WS e2e (RelayTransport <-> running server); move package into relux-works/tundra-relay with RelayProtocol; Dockerfile + CI + Coolify.
