# tundra-relay

A game-agnostic WebSocket relay for **Tundra Clans** multiplayer — a non-SharePlay transport that
lets clients play over the internet (and, later, from Windows).

The relay is a **dumb router**: it forwards opaque payloads between the peers in a room and tracks
membership. It never decodes game messages, so it stays compatible with the SharePlay protocol by
construction — the app feeds identical `MultiplayerEnvelope`s to its engine over either transport.

## Layout

- `Sources/RelayProtocol/` — the wire contract (`RelayFrame`, `RelayUpstream/RelayDownstream`,
  `RelayPeerID/RelayClientID`). Zero dependencies, no Apple-only frameworks. **Product: `RelayProtocol`**
  — the app depends on this via SPM (git URL).
- `server/` — the Hummingbird 2 relay server (`tundra-relay-server`), depends on `RelayProtocol`.

## Protocol

- Connect: `WSS /ws?room=<code>&client=<clientID>`.
- On connect the server sends `RelayDownstream.welcome(localPeer, peers)`, then `.peerJoined` /
  `.peerLeft` as membership changes.
- Clients send `RelayUpstream.data(RelayFrame{targets, payload})`; the server forwards
  `.data(from, payload)` to the targets (or every other peer when `targets == nil`).
- `GET /health` → `200 OK` (Coolify health check).
- Env: `PORT` (default `8080`), optional room secret (future).

## Run locally

```bash
cd server
swift run tundra-relay-server        # PORT=8080 by default
curl localhost:8080/health           # -> OK
```

## Deploy (CI → GHCR → Coolify)

`.github/workflows/deploy.yml` builds the Docker image on push to `main` and pushes it to
`ghcr.io/relux-works/tundra-relay`.

### One-time human setup

1. **Cloudflare**: create subdomain **`tundra-mp.<your-domain>`** → the relux host, **proxied**
   (orange cloud), **WebSockets enabled**. The client endpoint is `wss://tundra-mp.<your-domain>/ws`.
2. **GHCR**: make the package readable by Coolify, or add a GHCR **pull secret** in Coolify.
3. **Coolify** (on the relux host): new resource → *Docker Image* → `ghcr.io/relux-works/tundra-relay:latest`,
   port `8080`, health check `GET /health`, domain `tundra-mp.<your-domain>` (Coolify terminates TLS).
   Enable auto-deploy on new image, or set the `COOLIFY_DEPLOY_WEBHOOK` repo secret so CI triggers a
   redeploy after each push.

Then point the app at it: set `RelayServerURL = wss://tundra-mp.<your-domain>/ws` (scheme/Info.plist),
or update the default in `RelayServerConfig`.
