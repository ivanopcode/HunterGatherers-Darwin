import Foundation
import MultiplayerAPI
import HunterGatherersCore

public enum MultiplayerEngineEvent: Sendable, Equatable {
    case snapshot(MultiplayerSnapshot)
    case readyToApply(CommittedCommand)
    case rejected(commandID: UUID, reason: String)
}

public actor MultiplayerEngine {
    private let transport: any MultiplayerTransport
    private let validator: any CommandValidating

    private var role: MultiplayerRole = .client
    private var manifest: SessionManifest?
    private var lobby: [PeerID: LobbyPlayerInfo] = [:]
    private var hostPeerID: PeerID?

    private var localPeerID: PeerID?
    private var peers: Set<PeerID> = []
    private var connection: MultiplayerConnectionState = .idle
    private var sync: MultiplayerSyncState = .awaitingManifest

    private var lastCommittedSeq: Int = 0
    private var lastAppliedSeq: Int = 0

    private var committedBySeq: [Int: CommittedCommand] = [:]

    private var eventContinuation: AsyncStream<MultiplayerEngineEvent>.Continuation?
    public private(set) lazy var events: AsyncStream<MultiplayerEngineEvent> = {
        let (stream, continuation) = AsyncStream<MultiplayerEngineEvent>.makeStream()
        self.eventContinuation = continuation
        return stream
    }()

    private var tasks: [Task<Void, Never>] = []

    public init(
        transport: any MultiplayerTransport,
        validator: any CommandValidating = AcceptAllCommandValidator()
    ) {
        self.transport = transport
        self.validator = validator
    }

    deinit {
        eventContinuation?.finish()
    }

    public func startHosting(manifest: SessionManifest) async throws {
        await reset()
        role = .host
        self.manifest = manifest
        sync = .synced
        hostPeerID = nil
        try await startTransport()
        emitSnapshot()
    }

    public func startClient() async throws {
        await reset()
        role = .client
        manifest = nil
        sync = .awaitingManifest
        hostPeerID = nil
        try await startTransport()
        emitSnapshot()
    }

    /// Switches the engine into host mode while keeping the current transport connection.
    ///
    /// This is used for SharePlay where participants typically connect first, then the host starts the match.
    public func becomeHost(manifest: SessionManifest) async throws {
        guard let localPeerID else { throw MultiplayerTransportError.notConnected }
        if let host = lobbyHostPeerID(), host != localPeerID {
            throw MultiplayerEngineError.notLobbyHost
        }

        role = .host
        self.manifest = manifest
        sync = .synced
        hostPeerID = localPeerID

        lastCommittedSeq = 0
        lastAppliedSeq = 0
        committedBySeq.removeAll()

        try await broadcastFullSync()
        emitSnapshot()
    }

    public func stop() async {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        await transport.disconnect()
        connection = .disconnected(reason: nil)
        peers.removeAll()
        localPeerID = nil
        hostPeerID = nil
        emitSnapshot()
    }

    public func submit(_ command: GameCommand) async throws {
        guard let local = localPeerID else {
            throw MultiplayerTransportError.notConnected
        }
        guard let manifest else {
            throw CommandValidationError("Client is not synced yet.")
        }
        switch role {
        case .host:
            try await commit(command: command, commandID: UUID(), proposer: local, manifest: manifest)
        case .client:
            let proposal = CommandProposedPayload(commandID: UUID(), command: command)
            let envelope = MultiplayerEnvelope(
                sessionID: manifest.sessionID,
                sender: local,
                payload: .commandProposed(proposal)
            )
            try await transport.broadcast(envelope)
        }
    }

    public func updateLobby(displayName: String, preferredColor: PlayerColor?, isReady: Bool) async throws {
        guard let local = localPeerID else {
            throw MultiplayerTransportError.notConnected
        }
        guard manifest == nil else { return }

        // Keep a local copy so UI updates immediately even before host snapshot arrives.
        lobby[local] = LobbyPlayerInfo(peerID: local, displayName: displayName, preferredColor: preferredColor, isReady: isReady)
        emitSnapshot()

        let payload = LobbyUpdatePayload(displayName: displayName, preferredColor: preferredColor, isReady: isReady)
        let envelope = MultiplayerEnvelope(
            sessionID: currentSessionIDForPreMatch(),
            sender: local,
            payload: .lobbyUpdate(payload)
        )

        // Send to lobby host if possible; otherwise broadcast.
        if let host = lobbyHostPeerID(), host != local {
            do {
                try await transport.send(envelope, to: [host])
                return
            } catch {
                // fall back to broadcast
            }
        }
        try await transport.broadcast(envelope)
    }

    public func currentSnapshot() -> MultiplayerSnapshot {
        buildSnapshot()
    }

    // MARK: - Internals

    private func reset() async {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        peers.removeAll()
        localPeerID = nil
        connection = .idle
        sync = .awaitingManifest
        lobby.removeAll()
        hostPeerID = nil
        lastCommittedSeq = 0
        lastAppliedSeq = 0
        committedBySeq.removeAll()
    }

    private func startTransport() async throws {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()

        connection = .connecting
        emitSnapshot()

        try await transport.connect()

        tasks.append(Task { [transport] in
            for await event in await transport.events {
                await self.handleTransportEvent(event)
            }
        })

        tasks.append(Task { [transport] in
            for await envelope in await transport.incomingEnvelopes {
                await self.handleEnvelope(envelope)
            }
        })
    }

    private func handleTransportEvent(_ event: MultiplayerTransportEvent) async {
        switch event {
        case .connecting:
            connection = .connecting
        case let .connected(localPeer, peers):
            localPeerID = localPeer
            self.peers = peers
            connection = .connected(localPeer: localPeer, peers: peers)

            if lobby[localPeer] == nil {
                lobby[localPeer] = LobbyPlayerInfo(peerID: localPeer, displayName: "Player", preferredColor: nil, isReady: false)
            }
            if role == .host {
                hostPeerID = localPeer
            }
        case let .peerJoined(peerID):
            peers.insert(peerID)
            if let localPeerID, case .connected = connection {
                connection = .connected(localPeer: localPeerID, peers: peers)
            }
            await maybeSendSyncToNewPeer(peerID)
            await maybeSendLobbySnapshotToNewPeer(peerID)
            await maybeSendLocalLobbyUpdateToHost()
        case let .peerLeft(peerID):
            peers.remove(peerID)
            lobby.removeValue(forKey: peerID)
            if let localPeerID, case .connected = connection {
                connection = .connected(localPeer: localPeerID, peers: peers)
            }
            await maybeSendLocalLobbyUpdateToHost()
        case let .disconnected(reason):
            connection = .disconnected(reason: reason)
        }
        emitSnapshot()
    }

    private func handleEnvelope(_ envelope: MultiplayerEnvelope) async {
        if let current = manifest, envelope.sessionID != current.sessionID {
            // Ignore foreign sessions.
            return
        }

        switch envelope.payload {
        case let .manifest(incomingManifest):
            await handleIncomingManifest(incomingManifest)
        case let .lobbyUpdate(update):
            await handleLobbyUpdate(update, from: envelope.sender)
        case let .lobbySnapshot(snapshot):
            await handleLobbySnapshot(snapshot)
        case let .syncResponse(syncResponse):
            await handleSyncResponse(syncResponse, from: envelope.sender)
        case let .commandProposed(proposed):
            await handleCommandProposed(proposed, from: envelope.sender)
        case let .commandCommitted(committed):
            await handleCommandCommitted(committed, from: envelope.sender)
        case let .rejectCommand(rejection):
            eventContinuation?.yield(.rejected(commandID: rejection.commandID, reason: rejection.reason))
        case let .syncRequest(request):
            await handleSyncRequest(request, from: envelope.sender)
        case .hello, .ping, .pong:
            break
        }
    }

    private func handleIncomingManifest(_ incoming: SessionManifest) async {
        // Clients accept the manifest; hosts ignore unexpected manifest updates for now.
        guard role == .client else { return }
        manifest = incoming
        sync = .synced
        emitSnapshot()
    }

    private func handleLobbyUpdate(_ update: LobbyUpdatePayload, from peer: PeerID) async {
        guard manifest == nil else { return }
        guard let local = localPeerID else { return }
        guard let host = lobbyHostPeerID() else { return }

        // Only the lobby host applies updates and broadcasts a snapshot.
        guard local == host else { return }

        var entry = lobby[peer] ?? LobbyPlayerInfo(peerID: peer, displayName: update.displayName)
        entry.displayName = update.displayName
        entry.isReady = update.isReady

        if let requested = update.preferredColor {
            let isTakenByOther = lobby.values.contains(where: { $0.peerID != peer && $0.preferredColor == requested })
            entry.preferredColor = isTakenByOther ? nil : requested
        } else {
            entry.preferredColor = nil
        }

        lobby[peer] = entry
        await broadcastLobbySnapshot(hostPeerID: host)
    }

    private func handleLobbySnapshot(_ snapshot: LobbySnapshotPayload) async {
        guard manifest == nil else { return }
        lobby = Dictionary(uniqueKeysWithValues: snapshot.players.map { ($0.peerID, $0) })
        emitSnapshot()
    }

    private func handleSyncResponse(_ response: SyncResponsePayload, from sender: PeerID) async {
        // Client: accept manifest + log.
        guard role == .client else { return }
        hostPeerID = sender
        manifest = response.manifest
        sync = .synced

        for cmd in response.committed {
            committedBySeq[cmd.seq] = cmd
            lastCommittedSeq = max(lastCommittedSeq, cmd.seq)
        }
        await applyCommittedInOrder()
        emitSnapshot()
    }

    private func handleCommandProposed(_ proposed: CommandProposedPayload, from proposer: PeerID) async {
        guard role == .host else { return }
        guard let manifest else { return }

        do {
            try await validator.validate(proposed.command, from: proposer)
            try await commit(command: proposed.command, commandID: proposed.commandID, proposer: proposer, manifest: manifest)
        } catch {
            let reason: String
            if let e = error as? CommandValidationError {
                reason = e.message
            } else {
                reason = String(describing: error)
            }
            let payload = RejectCommandPayload(commandID: proposed.commandID, reason: reason)
            if let local = localPeerID {
                let envelope = MultiplayerEnvelope(sessionID: manifest.sessionID, sender: local, payload: .rejectCommand(payload))
                try? await transport.send(envelope, to: [proposer])
            }
            eventContinuation?.yield(.rejected(commandID: proposed.commandID, reason: reason))
        }
    }

    private func handleCommandCommitted(_ committed: CommandCommittedPayload, from sender: PeerID) async {
        if role == .client, hostPeerID == nil {
            hostPeerID = sender
        }
        let cmd = CommittedCommand(seq: committed.seq, commandID: committed.commandID, command: committed.command)
        committedBySeq[cmd.seq] = cmd
        lastCommittedSeq = max(lastCommittedSeq, cmd.seq)
        await applyCommittedInOrder()
        emitSnapshot()
    }

    private func handleSyncRequest(_ request: SyncRequestPayload, from peer: PeerID) async {
        guard role == .host else { return }
        guard let manifest else { return }

        let fromSeq = max(1, request.fromSeq)
        let committed = committedBySeq.keys
            .sorted()
            .filter { $0 >= fromSeq }
            .compactMap { committedBySeq[$0] }

        let payload = SyncResponsePayload(manifest: manifest, committed: committed)
        guard let local = localPeerID else { return }
        let envelope = MultiplayerEnvelope(sessionID: manifest.sessionID, sender: local, payload: .syncResponse(payload))

        do {
            try await transport.send(envelope, to: [peer])
        } catch {
            // Targeted send may be unsupported; fallback to broadcast.
            try? await transport.broadcast(envelope)
        }
    }

    private func maybeSendSyncToNewPeer(_ peer: PeerID) async {
        guard role == .host else { return }
        guard let manifest else { return }
        guard let local = localPeerID else { return }

        let committed = committedBySeq.keys
            .sorted()
            .compactMap { committedBySeq[$0] }

        let payload = SyncResponsePayload(manifest: manifest, committed: committed)
        let envelope = MultiplayerEnvelope(sessionID: manifest.sessionID, sender: local, payload: .syncResponse(payload))

        do {
            try await transport.send(envelope, to: [peer])
        } catch {
            // If targeted send is not supported, clients must request sync explicitly.
        }
    }

    private func maybeSendLobbySnapshotToNewPeer(_ peer: PeerID) async {
        guard manifest == nil else { return }
        guard let local = localPeerID else { return }
        guard let host = lobbyHostPeerID(), host == local else { return }

        do {
            try await transport.send(lobbySnapshotEnvelope(hostPeerID: host), to: [peer])
        } catch {
            // Best-effort.
        }
    }

    private func broadcastLobbySnapshot(hostPeerID: PeerID) async {
        guard manifest == nil else { return }
        do {
            try await transport.broadcast(lobbySnapshotEnvelope(hostPeerID: hostPeerID))
        } catch {
            // Ignore.
        }
        emitSnapshot()
    }

    private func maybeSendLocalLobbyUpdateToHost() async {
        guard manifest == nil else { return }
        guard let local = localPeerID else { return }
        guard let host = lobbyHostPeerID(), host != local else { return }
        guard let entry = lobby[local] else { return }

        let payload = LobbyUpdatePayload(displayName: entry.displayName, preferredColor: entry.preferredColor, isReady: entry.isReady)
        let envelope = MultiplayerEnvelope(sessionID: currentSessionIDForPreMatch(), sender: local, payload: .lobbyUpdate(payload))

        do {
            try await transport.send(envelope, to: [host])
        } catch {
            // Best-effort; fallback to broadcast for transports without targeted send.
            try? await transport.broadcast(envelope)
        }
    }

    private func lobbySnapshotEnvelope(hostPeerID: PeerID) -> MultiplayerEnvelope {
        let players = lobby.values.sorted(by: { $0.peerID.rawValue < $1.peerID.rawValue })
        let payload = LobbySnapshotPayload(hostPeerID: hostPeerID, players: players)
        let sender = localPeerID ?? hostPeerID
        return MultiplayerEnvelope(
            sessionID: currentSessionIDForPreMatch(),
            sender: sender,
            payload: .lobbySnapshot(payload)
        )
    }

    private func lobbyHostPeerID() -> PeerID? {
        guard let local = localPeerID else { return nil }
        return ([local] + peers.sorted(by: { $0.rawValue < $1.rawValue }))
            .min(by: { $0.rawValue < $1.rawValue })
    }

    private func currentSessionIDForPreMatch() -> UUID {
        manifest?.sessionID ?? UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
    }

    private func broadcastFullSync() async throws {
        guard role == .host else { return }
        guard let manifest else { return }
        guard let local = localPeerID else { throw MultiplayerTransportError.notConnected }

        let committed = committedBySeq.keys
            .sorted()
            .compactMap { committedBySeq[$0] }

        let payload = SyncResponsePayload(manifest: manifest, committed: committed)
        let envelope = MultiplayerEnvelope(sessionID: manifest.sessionID, sender: local, payload: .syncResponse(payload))
        try await transport.broadcast(envelope)
    }

    private func commit(command: GameCommand, commandID: UUID, proposer: PeerID, manifest: SessionManifest) async throws {
        guard let local = localPeerID else {
            throw MultiplayerTransportError.notConnected
        }
        let seq = lastCommittedSeq + 1
        let committed = CommittedCommand(seq: seq, commandID: commandID, command: command)
        committedBySeq[seq] = committed
        lastCommittedSeq = seq

        let payload = CommandCommittedPayload(seq: seq, commandID: commandID, command: command)
        let envelope = MultiplayerEnvelope(sessionID: manifest.sessionID, sender: local, payload: .commandCommitted(payload))

        try await transport.broadcast(envelope)
        await applyCommittedInOrder()
    }

    private func applyCommittedInOrder() async {
        while true {
            let expected = lastAppliedSeq + 1
            guard let next = committedBySeq[expected] else { return }
            lastAppliedSeq = next.seq
            eventContinuation?.yield(.readyToApply(next))
        }
    }

    private func emitSnapshot() {
        eventContinuation?.yield(.snapshot(buildSnapshot()))
    }

    private func buildSnapshot() -> MultiplayerSnapshot {
        let hostPeer: PeerID? = {
            if manifest == nil { return lobbyHostPeerID() }
            return hostPeerID
        }()

        let lobbySnapshot: MultiplayerLobbySnapshot? = {
            guard manifest == nil else { return nil }
            guard let host = lobbyHostPeerID() else { return nil }
            let players = lobby.values.sorted(by: { $0.peerID.rawValue < $1.peerID.rawValue })
            return MultiplayerLobbySnapshot(hostPeerID: host, players: players)
        }()

        return MultiplayerSnapshot(
            role: role,
            connection: connection,
            sync: sync,
            manifest: manifest,
            lobby: lobbySnapshot,
            peers: peers,
            localPeerID: localPeerID,
            hostPeerID: hostPeer,
            lastCommittedSeq: lastCommittedSeq,
            lastAppliedSeq: lastAppliedSeq
        )
    }
}
