# Progress — RelayTransport client

- Status: done
- MultiplayerRelay target: WebSocketClient + URLSessionWebSocketClient + RelayTransport (actor, MultiplayerTransport, Apple-free). 3/3 transport tests + in-memory relay hub.
- Wired into app: MultiplayerRelay product added to app-ios/app-macos (xcgen); RelayServerConfig (base URL via Info.plist RelayServerURL, default wss://tundra-mp.<domain>/ws) + RelayTransportProvider(room->RelayTransport); registered in IoC beside SharePlayTransport. Both targets build green.
- grep UIKit|GroupActivities|AppKit in RelayProtocol+MultiplayerRelay is EMPTY (acceptance met).
