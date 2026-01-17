import Foundation
import MultiplayerAPI

actor InMemoryTransportHub {
    private var transports: [PeerID: InMemoryTransport] = [:]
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

    func connect(_ transport: InMemoryTransport, peerID: PeerID) async -> Set<PeerID> {
        let existingPeers = Set(transports.keys)
        transports[peerID] = transport
        for (otherPeerID, other) in transports where otherPeerID != peerID {
            if suppressPeerJoinedNotificationsTo.contains(otherPeerID) { continue }
            await other.notifyPeerJoined(peerID)
        }
        return existingPeers
    }

    func disconnect(peerID: PeerID) async {
        transports.removeValue(forKey: peerID)
        for (otherPeerID, other) in transports {
            if suppressPeerLeftNotificationsTo.contains(otherPeerID) { continue }
            await other.notifyPeerLeft(peerID)
        }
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

    func deliver(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>?) async {
        if let peers {
            for peerID in peers {
                guard let transport = transports[peerID] else { continue }
                let outgoing = tamperIfNeeded(envelope, target: peerID)
                if shouldDrop(outgoing, target: peerID) { continue }
                await transport.receiveFromHub(outgoing)
            }
        } else {
            for (peerID, transport) in transports {
                let outgoing = tamperIfNeeded(envelope, target: peerID)
                if shouldDrop(outgoing, target: peerID) { continue }
                await transport.receiveFromHub(outgoing)
            }
        }
    }

    private func tamperIfNeeded(_ envelope: MultiplayerEnvelope, target peerID: PeerID) -> MultiplayerEnvelope {
        guard tamperNextPingHashPeers.contains(peerID) else { return envelope }
        guard case let .ping(ping) = envelope.payload else { return envelope }
        tamperNextPingHashPeers.remove(peerID)

        let tampered = PingPayload(
            nonce: ping.nonce,
            clientID: ping.clientID,
            activeMatchSessionID: ping.activeMatchSessionID,
            lastAppliedSeq: ping.lastAppliedSeq,
            appliedCommandsHash: "tampered",
            pausedClientID: ping.pausedClientID,
            pausedForNetworkUnstableClientID: ping.pausedForNetworkUnstableClientID
        )

        return MultiplayerEnvelope(
            protocolVersion: envelope.protocolVersion,
            sessionID: envelope.sessionID,
            sender: envelope.sender,
            messageID: envelope.messageID,
            sentAt: envelope.sentAt,
            payload: .ping(tampered)
        )
    }

    private func shouldDrop(_ envelope: MultiplayerEnvelope, target peerID: PeerID) -> Bool {
        if let seq = dropNextCommandCommittedSeqByPeer[peerID], case let .commandCommitted(payload) = envelope.payload {
            if payload.seq == seq {
                dropNextCommandCommittedSeqByPeer.removeValue(forKey: peerID)
                return true
            }
        }

        if let drop = dropNextSyncRequest, drop.to == peerID, envelope.sender == drop.from {
            if case .syncRequest = envelope.payload {
                dropNextSyncRequest = nil
                return true
            }
        }

        return false
    }
}

actor InMemoryTransport: MultiplayerTransport {
    let id: String = "inmemory"

    let capabilities: TransportCapabilities = .init(
        isOrderedReliable: true,
        supportsTargetedSend: true,
        maxPayloadBytes: nil
    )

    private let peerID: PeerID
    private let hub: InMemoryTransportHub

    private let eventsStream: AsyncStream<MultiplayerTransportEvent>
    private let eventContinuation: AsyncStream<MultiplayerTransportEvent>.Continuation

    private let incomingStream: AsyncStream<MultiplayerEnvelope>
    private let incomingContinuation: AsyncStream<MultiplayerEnvelope>.Continuation

    private var isConnected: Bool = false

    nonisolated var events: AsyncStream<MultiplayerTransportEvent> { eventsStream }
    nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { incomingStream }

    init(peerID: PeerID, hub: InMemoryTransportHub) {
        self.peerID = peerID
        self.hub = hub

        let (events, eventContinuation) = AsyncStream<MultiplayerTransportEvent>.makeStream()
        self.eventsStream = events
        self.eventContinuation = eventContinuation

        let (incoming, incomingContinuation) = AsyncStream<MultiplayerEnvelope>.makeStream()
        self.incomingStream = incoming
        self.incomingContinuation = incomingContinuation
    }

    func connect() async throws {
        eventContinuation.yield(.connecting)
        let existing = await hub.connect(self, peerID: peerID)
        isConnected = true
        eventContinuation.yield(.connected(localPeer: peerID, peers: existing))
    }

    func disconnect() async {
        guard isConnected else { return }
        isConnected = false
        await hub.disconnect(peerID: peerID)
        eventContinuation.yield(.disconnected(reason: nil))
    }

    func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws {
        guard isConnected else { throw MultiplayerTransportError.notConnected }
        await hub.deliver(envelope, to: peers)
    }

    func broadcast(_ envelope: MultiplayerEnvelope) async throws {
        guard isConnected else { throw MultiplayerTransportError.notConnected }
        await hub.deliver(envelope, to: nil)
    }

    // MARK: - Hub callbacks

    func receiveFromHub(_ envelope: MultiplayerEnvelope) async {
        incomingContinuation.yield(envelope)
    }

    func notifyPeerJoined(_ peer: PeerID) async {
        eventContinuation.yield(.peerJoined(peer))
    }

    func notifyPeerLeft(_ peer: PeerID) async {
        eventContinuation.yield(.peerLeft(peer))
    }
}
