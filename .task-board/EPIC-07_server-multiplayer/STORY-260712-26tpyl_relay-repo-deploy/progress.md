# Progress — Repo + CI + deploy

- Status: DEPLOYED (relux); public domain/TLS pending human
- relux-works/tundra-relay public + 0.1.0; RelayProtocol + server/ + Dockerfile + GitHub Actions. CI GREEN -> ghcr.io/relux-works/tundra-relay.
- DEPLOYED on the relux host (Mac, Swift 6.2.3, native) as a persistent launchd service works.relux.tundra-relay (PORT 8099, KeepAlive, RunAtLoad). /health returns 200.
- VERIFIED: two MultiplayerEngines played a full match through the deployed server (fullMatchOverLiveServer, via SSH tunnel) — acceptance #1 met.
- REMAINING (human): Cloudflare subdomain tundra-mp -> relux:8099 with TLS (public wss:// ingress) + apex domain; optional Coolify migration. Then set RelayServerConfig to wss://tundra-mp.<domain>/ws.
