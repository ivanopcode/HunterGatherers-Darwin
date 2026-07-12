# Progress — Verification

- Status: PARTIAL — engine/transport coverage is complete; app-instance and stable-deploy E2E remain.
- Every MultiplayerEngine behavior test runs over both direct and RelayTransport backends (23 × 2 cases),
  including membership loss, message loss/retry, reconnect-by-relaunch, heartbeat/desync recovery,
  persistence replay, lobby conflicts, and forged authority messages. All cases pass.
- A real local Hummingbird/WebSocket run passes `/health`, envelope relay, manifest sync, and one committed
  command. The env-gated tests now report Skipped when no endpoint is supplied instead of silently passing.
- The full iOS test plan passes on iPhone 17 / iOS 26.5; macOS and iOS app builds pass. Platform plist
  exclusions fixed the previously invalid iOS signature and restored hosted-test execution.
- Still required: a full match using real iOS + macOS app instances against the exact stable deployed image,
  plus proof of Coolify auto-deploy and stable WSS health/connectivity.
- UPDATE: the accurately named command-propagation live test passes against the hardened redeployed server
  over public WSS; it is still a smoke test, not a full match. Remaining: real iOS↔macOS app-instance full
  match, Coolify auto-deploy, and stable-domain WSS proof.
- DEPLOY AUDIT: Coolify itself is installed and healthy on `relux`, and its API supports prebuilt Docker
  image applications. No Tundra relay resource exists there yet; the API is bearer-token protected, the
  instance has no public FQDN, and the GitHub repository has no deploy secret. Creating the resource and
  CI trigger therefore still requires authorized Coolify API access plus the intended public domain.
