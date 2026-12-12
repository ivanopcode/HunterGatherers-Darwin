import Foundation
import MultiplayerAPI
import RelayProtocol

/// Non-SharePlay transport: exchanges `MultiplayerEnvelope`s through a WebSocket relay server.
///
/// The relay carries OPAQUE payloads + membership, so this transport is the only place that knows
/// both the game envelope and the relay wire format. All game authority stays in `MultiplayerEngine`,
/// exactly as with SharePlay — the two transports are interchangeable below the engine.
///
/// This type contains no Apple-only frameworks (only Foundation + the `WebSocketClient` abstraction),
/// so it compiles unchanged on a future Windows client with a NIO-backed socket.
public actor RelayTransport: MultiplayerTransport {
    public nonisolated let id: String = "relay"
    public nonisolated let capabilities = TransportCapabilities(
        isOrderedReliable: true,
        supportsTargetedSend: true,
        maxPayloadBytes: nil
    )

    private let eventsStream: AsyncStream<MultiplayerTransportEvent>
    private let eventContinuation: AsyncStream<MultiplayerTransportEvent>.Continuation
    public nonisolated var events: AsyncStream<MultiplayerTransportEvent> { eventsStream }

    private let incomingStream: AsyncStream<MultiplayerEnvelope>
    private let incomingContinuation: AsyncStream<MultiplayerEnvelope>.Continuation
    public nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { incomingStream }

    private let socket: any WebSocketClient
    private var localPeer: PeerID?
    private var connectedPeers: Set<PeerID> = []
    private var receiveTask: Task<Void, Never>?
    private var isDisconnecting = false

    public init(socket: any WebSocketClient) {
        self.socket = socket
        (eventsStream, eventContinuation) = AsyncStream<MultiplayerTransportEvent>.makeStream()
        (incomingStream, incomingContinuation) = AsyncStream<MultiplayerEnvelope>.makeStream()
    }

    deinit {
        eventContinuation.finish()
        incomingContinuation.finish()
        receiveTask?.cancel()
    }

    public func connect() async throws {
        guard receiveTask == nil else { return }
        isDisconnecting = false
        eventContinuation.yield(.connecting)
        try await socket.connect()

        let incoming = socket.incoming
        receiveTask = Task { [weak self] in
            for await data in incoming {
                await self?.handleIncoming(data)
            }
            await self?.handleSocketClosed()
        }
    }

    public func disconnect() async {
        isDisconnecting = true
        receiveTask?.cancel()
        receiveTask = nil
        await socket.close()
        connectedPeers.removeAll()
        localPeer = nil
        eventContinuation.yield(.disconnected(reason: DisconnectReason(message: "Left the online session.")))
    }

    public func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws {
        guard !peers.isEmpty else { return }
        try validateOutgoing(envelope)
        if let missingPeer = peers.first(where: { !connectedPeers.contains($0) }) {
            throw MultiplayerTransportError.peerNotFound(missingPeer)
        }
        let payload = try encode(envelope)
        let frame = RelayFrame(targets: peers.map { RelayPeerID($0.rawValue) }, payload: payload)
        try await sendUpstream(.data(frame))
    }

    public func broadcast(_ envelope: MultiplayerEnvelope) async throws {
        try validateOutgoing(envelope)
        let payload = try encode(envelope)
        try await sendUpstream(.data(RelayFrame(targets: nil, payload: payload)))
    }

    // MARK: - Wire

    private func encode(_ envelope: MultiplayerEnvelope) throws -> Data {
        do { return try RelayCoding.encode(envelope) }
        catch { throw MultiplayerTransportError.underlying("encode failed: \(error)") }
    }

    private func validateOutgoing(_ envelope: MultiplayerEnvelope) throws {
        guard let localPeer else {
            throw MultiplayerTransportError.notConnected
        }
        guard envelope.sender == localPeer else {
            throw MultiplayerTransportError.underlying("envelope sender does not match the local relay peer")
        }
    }

    private func sendUpstream(_ message: RelayUpstream) async throws {
        let data: Data
        do { data = try RelayCoding.encode(message) }
        catch { throw MultiplayerTransportError.underlying("encode failed: \(error)") }
        do { try await socket.send(data) }
        catch { throw MultiplayerTransportError.underlying("send failed: \(error)") }
    }

    private func handleIncoming(_ data: Data) {
        guard let message = try? RelayCoding.decode(RelayDownstream.self, from: data) else { return }
        switch message {
        case let .welcome(localPeer, peers):
            let local = PeerID(localPeer.value)
            let peerSet = Set(peers.map { PeerID($0.value) }).subtracting([local])
            self.localPeer = local
            self.connectedPeers = peerSet
            eventContinuation.yield(.connected(localPeer: local, peers: peerSet))

        case let .peerJoined(relayPeer):
            let peer = PeerID(relayPeer.value)
            guard peer != localPeer else { return }
            guard connectedPeers.insert(peer).inserted else { return }
            eventContinuation.yield(.peerJoined(peer))

        case let .peerLeft(relayPeer):
            let peer = PeerID(relayPeer.value)
            guard connectedPeers.remove(peer) != nil else { return }
            eventContinuation.yield(.peerLeft(peer))

        case let .data(relaySender, payload):
            let sender = PeerID(relaySender.value)
            guard sender != localPeer else { return }
            guard let envelope = try? RelayCoding.decode(MultiplayerEnvelope.self, from: payload) else { return }
            // The payload is opaque to the server, so its embedded sender is untrusted. Authenticate it
            // against the sender stamped by the relay before handing the envelope to the engine; otherwise
            // a peer could impersonate the elected host and forge authority-only payloads.
            guard envelope.sender == sender else { return }
            // A stamped data frame is also authoritative membership evidence. Inferring a join here
            // preserves the engine's hello-based recovery path if a membership notification is missed,
            // while still refusing payloads that forge their embedded sender.
            if connectedPeers.insert(sender).inserted {
                eventContinuation.yield(.peerJoined(sender))
            }
            incomingContinuation.yield(envelope)
        }
    }

    private func handleSocketClosed() {
        guard !isDisconnecting else { return }
        receiveTask = nil
        connectedPeers.removeAll()
        localPeer = nil
        eventContinuation.yield(.disconnected(reason: DisconnectReason(message: "Connection lost.")))
    }
}
