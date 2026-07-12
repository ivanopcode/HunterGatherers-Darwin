import Foundation

/// A peer's routing handle within a relay room. Opaque string; the app maps it to/from its own
/// `PeerID`. (In practice the relay uses the client's stable id as the peer id.)
public struct RelayPeerID: Codable, Hashable, Sendable, CustomStringConvertible {
    public let value: String
    public init(_ value: String) { self.value = value }
    public var description: String { value }
}

/// A stable per-install client identifier. Presented by the client when it connects; the server
/// derives the `RelayPeerID` from it.
public struct RelayClientID: Codable, Hashable, Sendable, CustomStringConvertible {
    public let value: String
    public init(_ value: String) { self.value = value }
    public var description: String { value }
}

/// A routed data frame. The `payload` is OPAQUE to the relay — typically an encoded
/// `MultiplayerEnvelope`. `targets == nil` means broadcast to every other peer in the room.
public struct RelayFrame: Codable, Sendable, Equatable {
    public let targets: [RelayPeerID]?
    public let payload: Data

    public init(targets: [RelayPeerID]?, payload: Data) {
        self.targets = targets
        self.payload = payload
    }
}

/// Messages the client sends to the relay server.
public enum RelayUpstream: Codable, Sendable, Equatable {
    /// Route an opaque frame to the given targets (or broadcast to all other peers if nil targets).
    case data(RelayFrame)
}

/// Messages the relay server sends to a client.
public enum RelayDownstream: Codable, Sendable, Equatable {
    /// Sent once on connect: the client's own peer id and the peers already in the room.
    case welcome(localPeer: RelayPeerID, peers: [RelayPeerID])
    /// Another peer joined the room.
    case peerJoined(RelayPeerID)
    /// Another peer left the room.
    case peerLeft(RelayPeerID)
    /// A relayed opaque payload, stamped with its sender.
    case data(from: RelayPeerID, payload: Data)
}

// MARK: - Wire coding helpers

/// JSON is used on the wire (WebSocket text/binary). These helpers keep encoding consistent across
/// the app and the server so the format never drifts.
public enum RelayCoding {
    public static func encode<T: Encodable>(_ value: T) throws -> Data {
        try JSONEncoder().encode(value)
    }

    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        try JSONDecoder().decode(type, from: data)
    }
}
