import Foundation
import Combine
import GroupActivities
import MultiplayerAPI

public actor SharePlayTransport: MultiplayerTransport {
    public let id: String = "shareplay"
    public let capabilities: TransportCapabilities = .init(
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

    private var session: GroupSession<TundraClansSharePlayActivity>?
    private var messenger: GroupSessionMessenger?

    private var participantByPeerID: [PeerID: Participant] = [:]
    private var localPeerID: PeerID?

    private var sessionListenerTask: Task<Void, Never>?
    private var sessionTasks: [Task<Void, Never>] = []

    public init() {
        let (events, eventContinuation) = AsyncStream<MultiplayerTransportEvent>.makeStream()
        self.eventsStream = events
        self.eventContinuation = eventContinuation

        let (incoming, incomingContinuation) = AsyncStream<MultiplayerEnvelope>.makeStream()
        self.incomingStream = incoming
        self.incomingContinuation = incomingContinuation
    }

    deinit {
        eventContinuation.finish()
        incomingContinuation.finish()
        sessionListenerTask?.cancel()
        sessionTasks.forEach { $0.cancel() }
    }

    public func connect() async throws {
        guard sessionListenerTask == nil else { return }
        eventContinuation.yield(.connecting)

        sessionListenerTask = Task {
            for await session in TundraClansSharePlayActivity.sessions() {
                await self.configure(session: session)
            }
        }
    }

    public func disconnect() async {
        await endCurrentSession(emitDisconnected: true, reason: .init(message: "Left SharePlay session."))
    }

    public func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws {
        guard let messenger else { throw MultiplayerTransportError.notConnected }
        guard !peers.isEmpty else { return }

        let participants = try peers.map { peerID -> Participant in
            guard let participant = participantByPeerID[peerID] else {
                throw MultiplayerTransportError.peerNotFound(peerID)
            }
            return participant
        }

        try await messenger.send(envelope, to: .only(Set(participants)))
    }

    public func broadcast(_ envelope: MultiplayerEnvelope) async throws {
        guard let messenger else { throw MultiplayerTransportError.notConnected }
        try await messenger.send(envelope)
    }

    // MARK: - Session handling

    private func configure(session: GroupSession<TundraClansSharePlayActivity>) async {
        let hadSession = self.session != nil || messenger != nil || localPeerID != nil
        await endCurrentSession(
            emitDisconnected: hadSession,
            reason: hadSession ? .init(message: "SharePlay session changed.") : nil
        )

        self.session = session
        session.join()

        let messenger = GroupSessionMessenger(session: session)
        self.messenger = messenger

        await rebuildParticipants(from: session.activeParticipants, local: session.localParticipant)
        emitConnected(peers: session.activeParticipants, local: session.localParticipant)

        sessionTasks.append(Task {
            for await (message, _) in messenger.messages(of: MultiplayerEnvelope.self) {
                await self.handleIncoming(message)
            }
        })

        sessionTasks.append(Task {
            for await active in session.$activeParticipants.values {
                await self.handleParticipantsUpdate(active)
            }
        })

        sessionTasks.append(Task {
            for await state in session.$state.values {
                if case .invalidated = state {
                    await self.endCurrentSession(emitDisconnected: true, reason: .init(message: "SharePlay session ended."))
                }
            }
        })
    }

    private func endCurrentSession(emitDisconnected: Bool, reason: DisconnectReason? = nil) async {
        sessionTasks.forEach { $0.cancel() }
        sessionTasks.removeAll()

        messenger = nil
        participantByPeerID.removeAll()
        localPeerID = nil

        if let session {
            session.leave()
        }
        session = nil

        if emitDisconnected {
            eventContinuation.yield(.disconnected(reason: reason))
        }
    }

    private func handleIncoming(_ envelope: MultiplayerEnvelope) async {
        incomingContinuation.yield(envelope)
    }

    private func handleParticipantsUpdate(_ active: Set<Participant>) async {
        guard let session else { return }
        let local = session.localParticipant

        let previous = Set(participantByPeerID.keys)
        await rebuildParticipants(from: active, local: local)
        let current = Set(participantByPeerID.keys)

        for joined in current.subtracting(previous) {
            eventContinuation.yield(.peerJoined(joined))
        }
        for left in previous.subtracting(current) {
            eventContinuation.yield(.peerLeft(left))
        }
    }

    private func rebuildParticipants(from active: Set<Participant>, local: Participant) async {
        participantByPeerID.removeAll()
        for participant in active where participant != local {
            let peer = PeerID(participant.id.uuidString)
            participantByPeerID[peer] = participant
        }
        localPeerID = PeerID(local.id.uuidString)
    }

    private func emitConnected(peers: Set<Participant>, local: Participant) {
        let localPeer = PeerID(local.id.uuidString)
        let otherPeers: Set<PeerID> = Set(peers.compactMap { participant in
            guard participant != local else { return nil }
            return PeerID(participant.id.uuidString)
        })
        eventContinuation.yield(.connected(localPeer: localPeer, peers: otherPeers))
    }
}
