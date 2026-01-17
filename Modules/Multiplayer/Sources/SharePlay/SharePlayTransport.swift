import Foundation
import Combine
import GroupActivities
import MultiplayerAPI

/// SharePlay transport adapter backed by `GroupActivities`.
///
/// This transport listens for `TundraClansSharePlayActivity` sessions and, when a session is active, uses
/// `GroupSessionMessenger` to exchange `MultiplayerEnvelope` messages.
///
/// Notes:
/// - SharePlay participants can join late; higher layers must perform explicit lobby/match sync.
/// - `PeerID` values are derived from `GroupSession.Participant.id.uuidString` and are ephemeral.
public actor SharePlayTransport: MultiplayerTransport, MultiplayerTransportSessionEnding {
    /// Transport identifier.
    public let id: String = "shareplay"
    /// Transport capabilities (SharePlay messaging is ordered/reliable and supports targeted sends).
    public let capabilities: TransportCapabilities = .init(
        isOrderedReliable: true,
        supportsTargetedSend: true,
        maxPayloadBytes: nil
    )

    private let eventsStream: AsyncStream<MultiplayerTransportEvent>
    private let eventContinuation: AsyncStream<MultiplayerTransportEvent>.Continuation
    /// Stream of transport connectivity events.
    public nonisolated var events: AsyncStream<MultiplayerTransportEvent> { eventsStream }

    private let incomingStream: AsyncStream<MultiplayerEnvelope>
    private let incomingContinuation: AsyncStream<MultiplayerEnvelope>.Continuation
    /// Stream of incoming multiplayer envelopes received from the SharePlay session.
    public nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { incomingStream }

    private var session: GroupSession<TundraClansSharePlayActivity>?
    private var messenger: GroupSessionMessenger?

    private var participantByPeerID: [PeerID: Participant] = [:]
    private var localPeerID: PeerID?

    private var sessionListenerTask: Task<Void, Never>?
    private var sessionTasks: [Task<Void, Never>] = []

    /// Creates a SharePlay transport.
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

    /// Starts listening for SharePlay sessions.
    ///
    /// When a `GroupSession` becomes available, the transport joins it and begins emitting events/envelopes.
    public func connect() async throws {
        guard sessionListenerTask == nil else { return }
        eventContinuation.yield(.connecting)

        sessionListenerTask = Task {
            for await session in TundraClansSharePlayActivity.sessions() {
                await self.configure(session: session)
            }
        }
    }

    /// Leaves the current SharePlay session (if any).
    public func disconnect() async {
        await endCurrentSession(emitDisconnected: true, reason: .init(message: "Left SharePlay session."))
    }

    public func endSessionForAll(reason: DisconnectReason?) async {
        let message = reason?.message ?? "SharePlay session ended."
        guard let session else {
            await endCurrentSession(emitDisconnected: true, reason: .init(message: message))
            return
        }

        session.end()
        await endCurrentSession(emitDisconnected: true, reason: .init(message: message), shouldLeave: false)
    }

    /// Sends an envelope to a strict set of peers.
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

    /// Broadcasts an envelope to all connected SharePlay participants.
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
                switch state {
                case .waiting:
                    // SharePlay can enter a transient "waiting" state during network transitions.
                    // Treat it as a degraded connection so higher layers pause input.
                    self.eventContinuation.yield(.connecting)
                case .joined:
                    await self.rebuildParticipants(from: session.activeParticipants, local: session.localParticipant)
                    self.emitConnected(peers: session.activeParticipants, local: session.localParticipant)
                case .invalidated:
                    await self.endCurrentSession(emitDisconnected: true, reason: .init(message: "SharePlay session ended."))
                @unknown default:
                    break
                }
            }
        })
    }

    private func endCurrentSession(emitDisconnected: Bool, reason: DisconnectReason? = nil, shouldLeave: Bool = true) async {
        sessionTasks.forEach { $0.cancel() }
        sessionTasks.removeAll()

        messenger = nil
        participantByPeerID.removeAll()
        localPeerID = nil

        if let session {
            if shouldLeave {
                session.leave()
            }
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
