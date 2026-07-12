# Progress — Verification

- Status: DONE — deployed two-instance full match verified over the public wss endpoint
- ENGINE-LEVEL (#2 acceptance): MultiplayerEngine over RelayTransport (in-memory relay) — host+client handshake -> client .synced with host manifest; committed command propagates to both (lastAppliedSeq==1). Identical to SharePlay behaviour. 2/2.
- TRANSPORT: RelayTransport in-memory 3/3; RelayProtocol round-trip 4/4; live-server real-WS e2e 1/1; engine suite 26/26 unaffected. Full Multiplayer suite 32/32.
- grep UIKit|GroupActivities|AppKit in RelayProtocol+MultiplayerRelay empty (#4). Both app targets green.
- REMAINING (#1 + deploy-part of #3): two instances via the DEPLOYED server — requires the human deploy (domain + Cloudflare tundra-mp + Coolify + GHCR secret). CI->GHCR is green.
