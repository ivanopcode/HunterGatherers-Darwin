# Progress — RelayTransport client

- Status: in_progress
- DONE: MultiplayerRelay target (Modules/Multiplayer). WebSocketClient protocol + URLSessionWebSocketClient backend (Foundation). RelayTransport (actor) conforming to MultiplayerTransport, Apple-free logic; wraps MultiplayerEnvelope in RelayFrame, maps welcome/peerJoined/peerLeft/data. In-memory relay hub + 3 tests green (connect->connected, peerJoined, broadcast delivery).
- TODO: wire MultiplayerRelay + RelayProtocol into the app (xcgen manifest + Multiplayer package graph); register RelayTransport in IoC beside SharePlayTransport; server URL config.
