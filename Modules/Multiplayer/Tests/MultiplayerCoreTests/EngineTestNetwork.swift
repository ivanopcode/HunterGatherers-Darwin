import Foundation
import Testing
import MultiplayerAPI
import MultiplayerRelay
import RelayProtocol
@testable import MultiplayerCore

/// Every engine behavior test runs once over the minimal direct transport and once through the
/// production `RelayTransport` wire adapter. The relay backend remains controllable so the same
/// loss, tampering, missed-membership, and reconnect scenarios exercise both paths.
enum EngineTestTransportKind: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case direct
    case relay

    var testDescription: String { rawValue }
}

struct EngineTestNetwork: Sendable {
    private enum Storage: Sendable {
        case direct(InMemoryTransportHub)
        case relay(RelayEngineTestHub)
    }

    private let storage: Storage

    init(kind: EngineTestTransportKind) {
        switch kind {
        case .direct:
            storage = .direct(InMemoryTransportHub())
        case .relay:
            storage = .relay(RelayEngineTestHub())
        }
    }

    func makeTransport(peerID: PeerID) -> EngineTestTransport {
        let transport: any MultiplayerTransport
        switch storage {
        case let .direct(hub):
            transport = InMemoryTransport(peerID: peerID, hub: hub)
        case let .relay(hub):
            transport = RelayTransport(socket: RelayEngineTestSocket(hub: hub, logicalPeerID: peerID))
        }
        return EngineTestTransport(logicalPeerID: peerID, transport: transport, network: self)
    }

    func suppressPeerJoinedNotifications(to peerID: PeerID) async {
        switch storage {
        case let .direct(hub):
            await hub.suppressPeerJoinedNotifications(to: peerID)
        case let .relay(hub):
            await hub.suppressPeerJoinedNotifications(to: peerID)
        }
    }

    func suppressPeerLeftNotifications(to peerID: PeerID) async {
        switch storage {
        case let .direct(hub):
            await hub.suppressPeerLeftNotifications(to: peerID)
        case let .relay(hub):
            await hub.suppressPeerLeftNotifications(to: peerID)
        }
    }

    func dropNextCommandCommitted(seq: Int, forPeer peerID: PeerID) async {
        switch storage {
        case let .direct(hub):
            await hub.dropNextCommandCommitted(seq: seq, forPeer: peerID)
        case let .relay(hub):
            await hub.dropNextCommandCommitted(seq: seq, forPeer: peerID)
        }
    }

    func dropNextSyncRequest(from sender: PeerID, to receiver: PeerID) async {
        switch storage {
        case let .direct(hub):
            await hub.dropNextSyncRequest(from: sender, to: receiver)
        case let .relay(hub):
            await hub.dropNextSyncRequest(from: sender, to: receiver)
        }
    }

    func tamperNextPingHash(forPeer peerID: PeerID) async {
        switch storage {
        case let .direct(hub):
            await hub.tamperNextPingHash(forPeer: peerID)
        case let .relay(hub):
            await hub.tamperNextPingHash(forPeer: peerID)
        }
    }

    fileprivate func connectedPeerID(for logicalPeerID: PeerID) async -> PeerID? {
        switch storage {
        case .direct:
            return logicalPeerID
        case let .relay(hub):
            return await hub.connectedPeerID(for: logicalPeerID)
        }
    }
}

struct EngineTestTransport: Sendable {
    let logicalPeerID: PeerID
    let transport: any MultiplayerTransport
    private let network: EngineTestNetwork

    fileprivate init(
        logicalPeerID: PeerID,
        transport: any MultiplayerTransport,
        network: EngineTestNetwork
    ) {
        self.logicalPeerID = logicalPeerID
        self.transport = transport
        self.network = network
    }

    func connect() async throws {
        try await transport.connect()
        for await event in transport.events {
            switch event {
            case .connected:
                return
            case let .disconnected(reason):
                throw MultiplayerTransportError.underlying(reason?.message ?? "test transport disconnected")
            case .connecting, .peerJoined, .peerLeft:
                continue
            }
        }
        throw MultiplayerTransportError.notConnected
    }

    func disconnect() async {
        await transport.disconnect()
    }

    func broadcast(sessionID: UUID, payload: MultiplayerPayload) async throws {
        guard let sender = await network.connectedPeerID(for: logicalPeerID) else {
            throw MultiplayerTransportError.notConnected
        }
        try await transport.broadcast(
            MultiplayerEnvelope(sessionID: sessionID, sender: sender, payload: payload)
        )
    }
}

extension MultiplayerEngine {
    init(
        transport: EngineTestTransport,
        localClientID: ClientID,
        validator: any CommandValidating = AcceptAllCommandValidator(),
        matchStore: (any MultiplayerMatchPersisting)? = nil
    ) {
        self.init(
            transport: transport.transport,
            localClientID: localClientID,
            validator: validator,
            matchStore: matchStore
        )
    }
}

/// Relay-wire equivalent of `InMemoryTransportHub`, including deterministic fault injection keyed
/// by logical test peer names while exposing connection-scoped IDs to `RelayTransport`.
private actor RelayEngineTestHub {
    private struct Connection {
        let logicalPeerID: PeerID
        let deliver: @Sendable (Data) -> Void
    }

    private var connections: [RelayPeerID: Connection] = [:]
    private var dropNextCommandCommittedSeqByPeer: [PeerID: Int] = [:]
    private var dropNextSyncRequest: (from: PeerID, to: PeerID)?
    private var tamperNextPingHashPeers: Set<PeerID> = []
    private var suppressPeerJoinedNotificationsTo: Set<PeerID> = []
    private var suppressPeerLeftNotificationsTo: Set<PeerID> = []

    func suppressPeerJoinedNotifications(to peerID: PeerID) {
        suppressPeerJoinedNotificationsTo.insert(peerID)
    }

    func suppressPeerLeftNotifications(to peerID: PeerID) {
        suppressPeerLeftNotificationsTo.insert(peerID)
    }

    func dropNextCommandCommitted(seq: Int, forPeer peerID: PeerID) {
        dropNextCommandCommittedSeqByPeer[peerID] = seq
    }

    func dropNextSyncRequest(from sender: PeerID, to receiver: PeerID) {
        dropNextSyncRequest = (from: sender, to: receiver)
    }

    func tamperNextPingHash(forPeer peerID: PeerID) {
        tamperNextPingHashPeers.insert(peerID)
    }

    func join(logicalPeerID: PeerID, deliver: @escaping @Sendable (Data) -> Void) -> RelayPeerID {
        let peerID = RelayPeerID("\(logicalPeerID.rawValue):\(UUID().uuidString)")
        let existingPeers = Array(connections.keys)
        connections[peerID] = Connection(logicalPeerID: logicalPeerID, deliver: deliver)
        send(.welcome(localPeer: peerID, peers: existingPeers), to: deliver)

        for (existingPeerID, connection) in connections where existingPeerID != peerID {
            guard !suppressPeerJoinedNotificationsTo.contains(connection.logicalPeerID) else { continue }
            send(.peerJoined(peerID), to: connection.deliver)
        }
        return peerID
    }

    func leave(peerID: RelayPeerID) {
        guard connections.removeValue(forKey: peerID) != nil else { return }
        for connection in connections.values {
            guard !suppressPeerLeftNotificationsTo.contains(connection.logicalPeerID) else { continue }
            send(.peerLeft(peerID), to: connection.deliver)
        }
    }

    func route(from sender: RelayPeerID, upstream data: Data) {
        guard let senderConnection = connections[sender] else { return }
        guard case let .data(frame)? = try? RelayCoding.decode(RelayUpstream.self, from: data) else { return }

        let targetPeerIDs = Set(frame.targets ?? connections.keys.filter { $0 != sender })
        for targetPeerID in targetPeerIDs where targetPeerID != sender {
            guard let target = connections[targetPeerID] else { continue }
            var payload = frame.payload
            if shouldDrop(payload, sender: senderConnection.logicalPeerID, target: target.logicalPeerID) {
                continue
            }
            payload = tamperIfNeeded(payload, target: target.logicalPeerID)
            send(.data(from: sender, payload: payload), to: target.deliver)
        }
    }

    func connectedPeerID(for logicalPeerID: PeerID) -> PeerID? {
        connections.first(where: { $0.value.logicalPeerID == logicalPeerID }).map { PeerID($0.key.value) }
    }

    private func shouldDrop(_ data: Data, sender: PeerID, target: PeerID) -> Bool {
        guard let envelope = try? RelayCoding.decode(MultiplayerEnvelope.self, from: data) else { return false }

        if let seq = dropNextCommandCommittedSeqByPeer[target],
           case let .commandCommitted(payload) = envelope.payload,
           payload.seq == seq {
            dropNextCommandCommittedSeqByPeer.removeValue(forKey: target)
            return true
        }

        if let drop = dropNextSyncRequest,
           drop.from == sender,
           drop.to == target,
           case .syncRequest = envelope.payload {
            dropNextSyncRequest = nil
            return true
        }

        return false
    }

    private func tamperIfNeeded(_ data: Data, target: PeerID) -> Data {
        guard tamperNextPingHashPeers.contains(target) else { return data }
        guard let envelope = try? RelayCoding.decode(MultiplayerEnvelope.self, from: data) else { return data }
        guard case let .ping(ping) = envelope.payload else { return data }
        tamperNextPingHashPeers.remove(target)

        let tampered = PingPayload(
            nonce: ping.nonce,
            clientID: ping.clientID,
            activeMatchSessionID: ping.activeMatchSessionID,
            lastAppliedSeq: ping.lastAppliedSeq,
            appliedCommandsHash: "tampered",
            pausedClientID: ping.pausedClientID,
            pausedForNetworkUnstableClientID: ping.pausedForNetworkUnstableClientID
        )
        let tamperedEnvelope = MultiplayerEnvelope(
            protocolVersion: envelope.protocolVersion,
            sessionID: envelope.sessionID,
            sender: envelope.sender,
            messageID: envelope.messageID,
            sentAt: envelope.sentAt,
            payload: .ping(tampered)
        )
        return (try? RelayCoding.encode(tamperedEnvelope)) ?? data
    }

    private func send(_ message: RelayDownstream, to deliver: @Sendable (Data) -> Void) {
        guard let data = try? RelayCoding.encode(message) else { return }
        deliver(data)
    }
}

private actor RelayEngineTestSocket: WebSocketClient {
    nonisolated let incoming: AsyncStream<Data>

    private let hub: RelayEngineTestHub
    private let logicalPeerID: PeerID
    private let incomingContinuation: AsyncStream<Data>.Continuation
    private var connectedPeerID: RelayPeerID?

    init(hub: RelayEngineTestHub, logicalPeerID: PeerID) {
        self.hub = hub
        self.logicalPeerID = logicalPeerID
        (incoming, incomingContinuation) = AsyncStream<Data>.makeStream()
    }

    func connect() async throws {
        guard connectedPeerID == nil else { return }
        let continuation = incomingContinuation
        connectedPeerID = await hub.join(logicalPeerID: logicalPeerID) { data in
            continuation.yield(data)
        }
    }

    func send(_ data: Data) async throws {
        guard let connectedPeerID else { throw MultiplayerTransportError.notConnected }
        await hub.route(from: connectedPeerID, upstream: data)
    }

    func close() async {
        guard let connectedPeerID else { return }
        self.connectedPeerID = nil
        await hub.leave(peerID: connectedPeerID)
        incomingContinuation.finish()
    }
}
