import Foundation
import MultiplayerAPI
import MultiplayerRelay

enum RelayServerConfigError: LocalizedError, Equatable {
    case notConfigured
    case invalidWebSocketURL

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Online play server is not configured for this build. Set RelayServerURL to a deployed wss endpoint."
        case .invalidWebSocketURL:
            return "RelayServerURL must be a valid ws or wss URL."
        }
    }
}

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
    func socketURL(room: String, clientID: String) throws -> URL {
        guard let scheme = baseURL.scheme?.lowercased(),
              scheme == "ws" || scheme == "wss",
              let host = baseURL.host,
              !host.isEmpty else {
            throw RelayServerConfigError.invalidWebSocketURL
        }
        guard !host.hasSuffix(".example.com"), host != "example.com" else {
            throw RelayServerConfigError.notConfigured
        }
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw RelayServerConfigError.invalidWebSocketURL
        }
        var items = (components.queryItems ?? []).filter { item in
            item.name != "room" && item.name != "client"
        }
        items.append(URLQueryItem(name: "room", value: room))
        items.append(URLQueryItem(name: "client", value: clientID))
        components.queryItems = items
        guard let url = components.url else {
            throw RelayServerConfigError.invalidWebSocketURL
        }
        return url
    }
}

/// Builds a `RelayTransport` bound to a specific room, for the "Play Online" flow. Registered in
/// IoC beside `SharePlayTransport`; the engine can be constructed with either transport.
struct RelayTransportProvider {
    let config: RelayServerConfig
    let clientID: ClientID

    func makeTransport(room: String) throws -> RelayTransport {
        let url = try config.socketURL(room: room, clientID: clientID.rawValue)
        return RelayTransport(socket: URLSessionWebSocketClient(url: url))
    }
}
