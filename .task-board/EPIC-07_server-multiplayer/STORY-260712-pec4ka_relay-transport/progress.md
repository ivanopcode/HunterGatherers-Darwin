# Progress — RelayTransport client

- Status: IMPLEMENTED — awaiting human review.
- RelayTransport now authenticates the embedded envelope sender against the relay-stamped connection peer,
  rejects unknown targeted peers and local-sender mismatches, and excludes the local peer from membership.
- The in-memory relay mirrors connection-scoped server identities. Regressions cover forged-authority
  payloads and invalid targets; the real local WebSocket smoke test passes.
- `UIKit|GroupActivities|AppKit` grep remains empty in RelayProtocol and MultiplayerRelay.
