# Progress — Repo + CI + Coolify deploy

- Status: in_progress
- DONE (code): tundra-relay/ self-contained layout (RelayProtocol root pkg + server/ subpkg). Dockerfile (multi-stage), GitHub Actions (build+push ghcr.io/relux-works/tundra-relay, optional Coolify webhook), README with one-time human steps.
- TODO: create relux-works/tundra-relay repo + push tundra-relay/ contents; repoint app dep from local path to git URL (tagged); then HUMAN: Cloudflare tundra-mp, Coolify project, GHCR secret, provide domain.
