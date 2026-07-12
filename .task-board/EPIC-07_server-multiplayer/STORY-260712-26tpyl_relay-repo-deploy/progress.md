# Progress — Repo + CI + Coolify deploy

- Status: in_progress
- DONE: relux-works/tundra-relay created + pushed (public) + tagged 0.1.0. Contains RelayProtocol (root) + server/ (Hummingbird) + Dockerfile + GitHub Actions (GHCR) + README. App repointed to the git URL.
- TODO (HUMAN): Cloudflare subdomain tundra-mp (proxied, WS on) + provide apex domain; Coolify project on relux host pulling ghcr.io/relux-works/tundra-relay (GHCR pull secret, port 8080, health /health); optional COOLIFY_DEPLOY_WEBHOOK secret. Then the DEPLOYED acceptance criteria can pass.
