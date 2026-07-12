# Progress — Verification

- Status: PARTIAL — automated smoke coverage is green; end-to-end acceptance is not demonstrated.
- In-memory RelayTransport covers host/client manifest sync and committed-command propagation; the complete
  Multiplayer package remains green. This is not yet a parameterized run of every engine scenario.
- A real local Hummingbird/WebSocket run passes `/health`, envelope relay, manifest sync, and one committed
  command. The env-gated tests now report Skipped when no endpoint is supplied instead of silently passing.
- The full iOS test plan passes on iPhone 17 / iOS 26.5; macOS and iOS app builds pass. Platform plist
  exclusions fixed the previously invalid iOS signature and restored hosted-test execution.
- Still required: a full match using real iOS + macOS app instances against the exact stable deployed image,
  plus proof of Coolify auto-deploy and stable WSS health/connectivity.
- UPDATE: live full-match engine test (committedCommandPropagatesOverLiveServer) passes against the HARDENED redeployed server over public wss. STILL OPEN: real iOS<->macOS app-instance match + full existing engine suite parameterized over RelayTransport (not just sync/one command).
