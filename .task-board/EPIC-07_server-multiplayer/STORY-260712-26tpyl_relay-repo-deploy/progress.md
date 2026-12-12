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

- UPDATE: standalone hardening (membership/routing/lease/ROOM_SECRET, RelayProtocol doc) committed cce0c81 + pushed to relux-works/tundra-relay; Linux Docker CI GREEN on this revision (protocol+server tests run in the image) -> GHCR updated. Hardened server REDEPLOYED on relux (rebuilt, launchd restarted, /health 200); live engine test passes against it over the public wss.
- STILL OPEN: real Coolify auto-deploy (currently native launchd + quick tunnel); stable wss://tundra-mp.<domain> (needs apex domain).

- UNBLOCKED 2026-09-06: Coolify API access now exists. Root-ability token `tundra-relay-agent` (id 16)
  minted on the `relux` host and stored in the macOS login keychain (service `coolify-api-token`,
  account `coolify-relux`); verified against `/api/v1/version`, `/teams`, `/servers`. Coolify 4.0.0,
  team id 0, server uuid `hj909ahxkhrxjvm9gz7a9t8y`, API on `127.0.0.1:8000` via docker context
  `colima-coolify`. Creating the relay application resource no longer needs human Coolify access.
- DOMAIN RESOLVED (design): `*.relux.works` is the house pattern — `barycenter.relux.works` and
  `board.relux.works` are plain A records to `198.206.134.106` served by the `coolify-proxy` Traefik
  with valid certs. So `tundra-mp.relux.works` is the endpoint to use.
- STILL BLOCKED (2 items, both need the owner):
  1. DNS — `tundra-mp.relux.works` does not exist and there is no wildcard record. Needs one A record
     to `198.206.134.106`. No Cloudflare API token is available locally and `cloudflared` on relux has
     no `cert.pem`, so this needs either the Cloudflare dashboard or a scoped Zone:DNS:Edit token.
  2. REGISTRY — the repo `relux-works/tundra-relay` is public but its GHCR **package** is private
     (2 versions, anonymous pull 403). Coolify cannot pull it. Either publish the package or give
     Coolify a `read:packages` credential. Publishing is outward-facing, so it was left untouched.
- CORRECTION: an earlier note here said the image is public. The repository is public; the container
  package is not.
