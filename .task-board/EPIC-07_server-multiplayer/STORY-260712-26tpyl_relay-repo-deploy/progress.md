# Progress — Repo + CI + deploy

- Status: DONE (public wss live); stable tundra-mp.<domain> needs user domain
- relux-works/tundra-relay public + 0.1.0; RelayProtocol + server/ + Dockerfile + GitHub Actions. CI GREEN -> ghcr.io/relux-works/tundra-relay.
- DEPLOYED on relux (Mac, Swift native) as launchd service works.relux.tundra-relay (PORT 8099, KeepAlive+RunAtLoad). /health 200.
- PUBLIC INGRESS: cloudflared Quick Tunnel on relux -> public TLS wss. Verified over the internet: /health HTTP 200 and two engines play a full match through the public wss endpoint.
- Acceptance #1-#4 all met. NOTE: the quick-tunnel URL is ephemeral; for a stable wss://tundra-mp.<domain>/ws the user provides an apex domain + a named Cloudflare tunnel/DNS -> relux:8099 (then set RelayServerConfig). Optional: migrate service to Coolify.
