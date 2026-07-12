# Progress — RelayProtocol wire types

- Status: done (local package Modules/RelayProtocol; to be extracted to relux-works/tundra-relay later).
- RelayFrame{targets:[RelayPeerID]?, payload:Data(opaque)}, RelayUpstream.data, RelayDownstream.{welcome,peerJoined,peerLeft,data}, RelayPeerID/RelayClientID, RelayCoding (JSON). Zero deps, Apple-free.
- 4/4 round-trip Codable tests pass (swift test).
