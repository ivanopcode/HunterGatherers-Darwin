import Foundation
import MultiplayerAPI
import MultiplayerRelay

/// Configuration for the WebSocket relay server.
///
/// The base URL defaults to the deployed relay and can be overridden per build/scheme via the
/// Info.plist key `RelayServerURL` (useful for pointing at a local server during development).
struct RelayServerConfig {
    let baseURL: URL

    static let `default`: RelayServerConfig = {
        if let string = Bundle.main.object(forInfoDictionaryKey: "RelayServerURL") as? String,
           let url = URL(string: string) {
            return RelayServerConfig(baseURL: url)
        }
        // NOTE: replace the host once the Cloudflare `tundra-mp` subdomain is live, or set
        // RelayServerURL in the scheme/Info.plist.
        return RelayServerConfig(baseURL: URL(string: "wss://tundra-mp.example.com/ws")!)
    }()

    /// Builds the per-session socket URL: `wss://…/ws?room=<code>&client=<clientID>`.
    func socketURL(room: String, clientID: String) -> URL {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            return baseURL
        }
        var items = components.queryItems ?? []
        items.append(URLQueryItem(name: "room", value: room))
        items.append(URLQueryItem(name: "client", value: clientID))
        components.queryItems = items
        return components.url ?? baseURL
    }
}

/// Builds a `RelayTransport` bound to a specific room, for the "Play Online" flow. Registered in
/// IoC beside `SharePlayTransport`; the engine can be constructed with either transport.
struct RelayTransportProvider {
    let config: RelayServerConfig
    let clientID: ClientID

    func makeTransport(room: String) -> RelayTransport {
        let url = config.socketURL(room: room, clientID: clientID.rawValue)
        return RelayTransport(socket: URLSessionWebSocketClient(url: url))
    }
}
