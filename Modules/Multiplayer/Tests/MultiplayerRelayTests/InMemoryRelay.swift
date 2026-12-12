import Foundation
import RelayProtocol
import MultiplayerAPI
import MultiplayerRelay

/// In-memory relay hub mirroring the server's routing semantics (welcome, membership, opaque
/// forwarding) so `RelayTransport` can be exercised end-to-end without a real WebSocket server.
/// This also doubles as the reference behaviour for the Hummingbird server.
actor InMemoryRelayHub {
    private struct Client {
        let clientID: RelayClientID
        let deliver: @Sendable (Data) -> Void
    }

    private var clients: [RelayPeerID: Client] = [:]
    private var suppressNextPeerJoinedForClientIDs: Set<RelayClientID> = []

    func suppressNextPeerJoined(for clientID: RelayClientID) {
        suppressNextPeerJoinedForClientIDs.insert(clientID)
    }

    func join(clientID: RelayClientID, deliver: @escaping @Sendable (Data) -> Void) -> RelayPeerID {
        let peer = RelayPeerID("\(clientID.value):\(UUID().uuidString)")
        let existing = Array(clients.keys)
        clients[peer] = Client(clientID: clientID, deliver: deliver)
        if let welcome = try? RelayCoding.encode(RelayDownstream.welcome(localPeer: peer, peers: existing)) {
            deliver(welcome)
        }
        if let joined = try? RelayCoding.encode(RelayDownstream.peerJoined(peer)) {
            for (id, other) in clients where id != peer {
                if suppressNextPeerJoinedForClientIDs.remove(other.clientID) != nil { continue }
                other.deliver(joined)
            }
        }
        return peer
    }

    func leave(peer: RelayPeerID) {
        clients[peer] = nil
        if let left = try? RelayCoding.encode(RelayDownstream.peerLeft(peer)) {
            for (_, other) in clients { other.deliver(left) }
        }
    }

    func route(from sender: RelayPeerID, upstream data: Data) {
        guard case let .data(frame)? = try? RelayCoding.decode(RelayUpstream.self, from: data) else { return }
        let targets = frame.targets ?? clients.keys.filter { $0 != sender }
        guard let down = try? RelayCoding.encode(RelayDownstream.data(from: sender, payload: frame.payload)) else { return }
        for id in targets where id != sender { clients[id]?.deliver(down) }
    }
}

/// A `WebSocketClient` that talks to an `InMemoryRelayHub` instead of a real socket.
final class InMemoryWebSocketClient: WebSocketClient, @unchecked Sendable {
    private let hub: InMemoryRelayHub
    private let clientID: RelayClientID
    private var peer: RelayPeerID?
    private let incomingStream: AsyncStream<Data>
    private let incomingContinuation: AsyncStream<Data>.Continuation

    var incoming: AsyncStream<Data> { incomingStream }

    init(hub: InMemoryRelayHub, clientID: String) {
        self.hub = hub
        self.clientID = RelayClientID(clientID)
        (incomingStream, incomingContinuation) = AsyncStream<Data>.makeStream()
    }

    func connect() async throws {
        let continuation = incomingContinuation
        peer = await hub.join(clientID: clientID) { data in continuation.yield(data) }
    }

    func send(_ data: Data) async throws {
        guard let peer else { throw MultiplayerTransportError.notConnected }
        await hub.route(from: peer, upstream: data)
    }

    func close() async {
        if let peer {
            await hub.leave(peer: peer)
            self.peer = nil
        }
        incomingContinuation.finish()
    }
}
