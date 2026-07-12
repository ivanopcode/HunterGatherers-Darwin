# Progress — RelayTransport client

- Status: IMPLEMENTED — awaiting human review.
- RelayTransport now authenticates the embedded envelope sender against the relay-stamped connection peer,
  rejects unknown targeted peers and local-sender mismatches, and excludes the local peer from membership.
- The in-memory relay mirrors connection-scoped server identities. Regressions cover forged-authority
  payloads and invalid targets; the real local WebSocket smoke test passes.
- Valid server-stamped data now infers missing membership before delivery, preserving the engine's
  hello-based recovery path when `peerJoined` is missed without trusting the embedded sender.
- The complete 23-scenario MultiplayerEngine suite passes through RelayTransport as well as direct transport.
- `UIKit|GroupActivities|AppKit` grep remains empty in RelayProtocol and MultiplayerRelay.
