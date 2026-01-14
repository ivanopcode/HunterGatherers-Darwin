import Foundation

public enum MultiplayerTransportEvent: Sendable, Equatable {
    case connecting
    case connected(localPeer: PeerID, peers: Set<PeerID>)
    case peerJoined(PeerID)
    case peerLeft(PeerID)
    case disconnected(reason: DisconnectReason?)
}

public struct DisconnectReason: Sendable, Equatable, Codable {
    public let message: String

    public init(message: String) {
        self.message = message
    }
}

public enum MultiplayerTransportError: Error, Sendable, Equatable {
    case notConnected
    case targetedSendUnsupported
    case peerNotFound(PeerID)
    case messageTooLarge
    case underlying(String)
}

public protocol MultiplayerTransport: Actor {
    nonisolated var id: String { get }
    nonisolated var capabilities: TransportCapabilities { get }

    nonisolated var events: AsyncStream<MultiplayerTransportEvent> { get }
    nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { get }

    func connect() async throws
    func disconnect() async

    func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws
    func broadcast(_ envelope: MultiplayerEnvelope) async throws
}
