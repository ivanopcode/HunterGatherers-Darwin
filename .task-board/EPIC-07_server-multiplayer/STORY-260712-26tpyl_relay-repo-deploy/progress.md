# Progress — Repo + CI + Coolify deploy

- Status: in_progress (code done; deploy human-gated)
- DONE: relux-works/tundra-relay public, tagged 0.1.0. RelayProtocol + server/ + Dockerfile + GitHub Actions. CI GREEN: Docker builds on Linux (fixed Data(buffer:)->Data(readableBytesView)) and pushes ghcr.io/relux-works/tundra-relay.
- TODO (HUMAN, unblocks the deployed acceptance): provide apex domain; Cloudflare tundra-mp (proxied, WS on); Coolify project pulling the GHCR image (pull secret, port 8080, health /health, domain); optional COOLIFY_DEPLOY_WEBHOOK secret. Then set RelayServerURL / RelayServerConfig default to wss://tundra-mp.<domain>/ws.
