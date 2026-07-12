# Progress — Repo + CI + deploy

- Status: BLOCKED ON DEPLOYMENT — repo/image exist; required Coolify path is not verified.
- `relux-works/tundra-relay` is public and tag 0.1.0 supplies RelayProtocol. The last main workflow
  (653b646) successfully built and pushed `latest` + SHA tags to GHCR.
- The repository has no Actions secrets, and the workflow log explicitly says `COOLIFY_DEPLOY_WEBHOOK`
  is not set. There is no evidence that Coolify polling is configured.
- The observed service is a native launchd process behind an ephemeral Cloudflare Quick Tunnel. That is
  useful smoke infrastructure, but it does not satisfy CI→GHCR→Coolify or a stable
  `wss://tundra-mp.<domain>/ws` endpoint.
- Audit hardening (server tests in the Docker build, join validation/secret, connection-scoped peers,
  membership-safe routing) is currently uncommitted in the standalone checkout and has not been published
  or deployed. Docker itself is unavailable in the local environment, so only native Swift builds/tests ran.
