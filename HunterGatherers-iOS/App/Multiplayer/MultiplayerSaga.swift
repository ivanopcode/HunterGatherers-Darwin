import Foundation
import Relux
import MultiplayerCore
import MultiplayerAPI
import HunterGatherersCore
import HunterGatherersGameLoop
#if canImport(UIKit)
import UIKit
#endif

/// Relux saga bridging `MultiplayerEngine` events into the game loop.
///
/// Responsibilities:
/// - starts the multiplayer engine (SharePlay listener) when the app requests it
/// - updates `MultiplayerState` with `MultiplayerSnapshot` values for UI
/// - routes committed multiplayer commands into `GameLoopSaga` by dispatching `GameEffect`s
/// - coordinates recovery flows (full resync) when the engine reports a desync
public actor MultiplayerSaga: Relux.Saga {
    private let engine: MultiplayerEngine
    private let lobbyIdentityStore: LobbyIdentityStore

    private var engineTask: Task<Void, Never>?
    private var _injectedDispatcher: Relux.Dispatcher?

    private var didStartGameSessionID: UUID?
    private var bufferedCommittedCommands: [(sessionID: UUID, command: CommittedCommand)] = []
    private var didSendInitialLobbyUpdate: Bool = false

    init(engine: MultiplayerEngine, lobbyIdentityStore: LobbyIdentityStore) {
        self.engine = engine
        self.lobbyIdentityStore = lobbyIdentityStore
    }

    /// Injects an isolated dispatcher for testing.
    public func injectDispatcher(_ dispatcher: Relux.Dispatcher) {
        self._injectedDispatcher = dispatcher
    }

    /// The dispatcher used to emit Relux actions/effects.
    ///
    /// In production this is `Relux.shared.dispatcher`. Tests can inject a local dispatcher.
    public var dispatcher: Relux.Dispatcher {
        get async {
            if let d = _injectedDispatcher { return d }
            return await Relux.shared.dispatcher
        }
    }

    /// Handles multiplayer-related effects.
    ///
    /// The UI layer dispatches `MultiplayerEffect` values, and this saga performs the required side effects.
    public func apply(_ effect: any Relux.Effect) async {
        guard let effect = effect as? MultiplayerEffect else { return }

        switch effect {
        case .startSharePlayListening:
            await startListening()
        case .stop:
            await stop()
        case .leaveSession:
            await leaveSession()
        case .endMatch:
            await endMatch()
        case let .submit(commandID, command):
            await submit(commandID: commandID, command: command)
        case .forceResync:
            await forceResync()
        case let .updateLobby(displayName, preferredColor, isReady):
            await updateLobby(displayName: displayName, preferredColor: preferredColor, isReady: isReady)
        case let .hostSharePlayMatch(sessionID):
            await hostSharePlayMatch(sessionID: sessionID)
        }
    }

    private func startListening() async {
        guard engineTask == nil else { return }

        do {
            try await engine.startClient()
        } catch {
            await reportError("Failed to start SharePlay listener: \(error)")
            return
        }

        let dispatcher = await self.dispatcher
        engineTask = Task {
            for await event in await engine.events {
                guard !Task.isCancelled else { break }
                switch event {
                case let .snapshot(snapshot):
                    await dispatcher.actions { MultiplayerAction.setSnapshot(snapshot) }
                    await self.maybeHandleLostMatch(from: snapshot)
                    await self.maybeSendDefaultLobbyUpdate(from: snapshot)
                    await self.maybeStartGame(from: snapshot)
                case let .rejected(commandID, reason):
                    // Clear any optimistic UI tied to the rejected command so the local client never “sticks”
                    // in a pending state after reconnect.
                    await dispatcher.actions {
                        MultiplayerAction.setLastError(reason)
                        UI.GameBoard.Action.clearOptimisticPlacement(commandID: commandID)
                    }
                case let .needsFullResync(reason):
                    await self.handleNeedsFullResync(reason: reason)
                case let .readyToApply(sessionID, command):
                    await self.handleCommittedCommand(sessionID: sessionID, committed: command)
                case let .matchEnded(payload):
                    await self.handleMatchEnded(payload)
                }
            }
        }
    }

    private func maybeHandleLostMatch(from snapshot: MultiplayerSnapshot) async {
        guard didStartGameSessionID != nil else { return }
        guard snapshot.manifest == nil else { return }

        didStartGameSessionID = nil
        bufferedCommittedCommands.removeAll()

        let dispatcher = await self.dispatcher
        await dispatcher.actions { UI.GameBoard.Action.resetToSetup }

        if case let .disconnected(reason) = snapshot.connection, let reason {
            await dispatcher.actions { MultiplayerAction.setLastError(reason.message) }
        }
    }

    private func handleNeedsFullResync(reason: String) async {
        let snapshot = await engine.currentSnapshot()
        guard let manifest = snapshot.manifest else { return }

        do {
            let builder = MultiplayerGameSetupBuilder()
            let setup = try await builder.makeSetup(from: manifest, localClientID: snapshot.localClientID)

            let dispatcher = await self.dispatcher
            await dispatcher.actions {
                MultiplayerAction.setLastError(reason)
                // Any local-only optimistic UI must be cleared before restarting the match state.
                UI.GameBoard.Action.clearOptimisticPlacementAll
                GameEffect.startGame(setup)
            }
            didStartGameSessionID = manifest.sessionID
            bufferedCommittedCommands.removeAll()

            await engine.beginFullResyncFromStart()
        } catch {
            await reportError("Failed to resync match: \(error.localizedDescription)")
        }
    }

    private func stop() async {
        engineTask?.cancel()
        engineTask = nil
        await engine.stop()
        didStartGameSessionID = nil
        bufferedCommittedCommands.removeAll()
        didSendInitialLobbyUpdate = false

        let dispatcher = await self.dispatcher
        await dispatcher.actions { MultiplayerAction.setLastError(nil) }
    }

    private func leaveSession() async {
        let snapshot = await engine.currentSnapshot()
        if case .connected = snapshot.connection, snapshot.hostClientID == snapshot.localClientID {
            // SharePlay is transport-scoped; if the elected host leaves, end the session for everyone to avoid
            // stranding other peers in an unhosted session.
            do {
                try await engine.endTransportSessionForAll()
            } catch {
                await engine.leaveSession()
            }
        } else {
            await engine.leaveSession()
        }
        didStartGameSessionID = nil
        bufferedCommittedCommands.removeAll()
        didSendInitialLobbyUpdate = false

        let dispatcher = await self.dispatcher
        await dispatcher.actions { UI.GameBoard.Action.resetToSetup }
        await dispatcher.actions { MultiplayerAction.setLastError(nil) }
    }

    private func endMatch() async {
        let snapshot = await engine.currentSnapshot()
        if snapshot.manifest != nil, snapshot.hostClientID == snapshot.localClientID {
            do {
                try await engine.endMatch()
            } catch {
                await reportError("Failed to end match: \(error.localizedDescription)")
            }
        } else {
            await leaveSession()
        }
    }

    private func submit(commandID: UUID, command: GameCommand) async {
        do {
            try await engine.submit(command, commandID: commandID)
        } catch {
            let dispatcher = await self.dispatcher
            await dispatcher.actions {
                MultiplayerAction.setLastError("Failed to send command: \(error)")
                // If the submit failed locally (notConnected / paused / etc.), clear optimism immediately.
                UI.GameBoard.Action.clearOptimisticPlacement(commandID: commandID)
            }
        }
    }

    private func forceResync() async {
        let snapshot = await engine.currentSnapshot()
        if snapshot.role == .host, snapshot.manifest != nil {
            do {
                try await engine.pushFullSyncToPeers()
            } catch {
                await reportError("Failed to send sync snapshot: \(error)")
            }
            return
        }

        await handleNeedsFullResync(reason: "Manual resync requested.")
    }

    private func updateLobby(displayName: String, preferredColor: PlayerColor?, isReady: Bool) async {
        do {
            try await engine.updateLobby(displayName: displayName, preferredColor: preferredColor, isReady: isReady)
            await lobbyIdentityStore.saveDisplayNameIfMeaningful(displayName)
            await lobbyIdentityStore.savePreferredColorIfPresent(preferredColor)
            didSendInitialLobbyUpdate = true
        } catch {
            await reportError("Failed to update lobby: \(error)")
        }
    }

    private func hostSharePlayMatch(sessionID: UUID) async {
        let snapshot = await engine.currentSnapshot()

        guard case let .connected(_, peers) = snapshot.connection else {
            await reportError("SharePlay session is not connected yet.")
            return
        }

        let builder = MultiplayerGameSetupBuilder()
        let resourceName = builder.currentTileDatabaseResourceName()

        guard let lobby = snapshot.lobby else {
            await reportError("Lobby is not ready yet.")
            return
        }

        let orderedLobbyPlayers = lobby.players.sorted(by: { $0.clientID.rawValue < $1.clientID.rawValue })
        let expectedLobbyCount = 1 + peers.count
        let connectedLobbyPlayers = orderedLobbyPlayers.filter(\.isConnected)
        guard connectedLobbyPlayers.count == expectedLobbyCount else {
            await reportError("Waiting for all participants to join the lobby.")
            return
        }

        guard lobby.hostClientID == snapshot.localClientID else {
            await reportError("Only the lobby host can start the match.")
            return
        }

        guard connectedLobbyPlayers.allSatisfy(\.isReady) else {
            await reportError("All players must be Ready before starting.")
            return
        }

        let assignments: [PlayerAssignment] = connectedLobbyPlayers.compactMap { player in
            guard let color = player.preferredColor else { return nil }
            return PlayerAssignment(clientID: player.clientID, playerColor: color, displayName: player.displayName)
        }

        guard assignments.count == connectedLobbyPlayers.count else {
            await reportError("All players must pick a color before starting.")
            return
        }

        let colors = assignments.map(\.playerColor)
        guard Set(colors).count == colors.count else {
            await reportError("Each player must pick a unique color before starting.")
            return
        }

        do {
            let manifest = try await builder.makeManifest(
                sessionID: sessionID,
                hostClientID: snapshot.localClientID,
                assignments: assignments,
                tileDatabaseResourceName: resourceName
            )

            try await engine.becomeHost(manifest: manifest)
            let dispatcher = await self.dispatcher
            let updatedSnapshot = await engine.currentSnapshot()
            await dispatcher.actions { MultiplayerAction.setSnapshot(updatedSnapshot) }

            // Start local engine from the same manifest.
            let setup = try await builder.makeSetup(from: manifest, localClientID: snapshot.localClientID)
            await dispatcher.actions { GameEffect.startGame(setup) }
            didStartGameSessionID = manifest.sessionID

            await flushBufferedCommands()
        } catch {
            await reportError("Failed to start match: \(error.localizedDescription)")
        }
    }

    private func maybeStartGame(from snapshot: MultiplayerSnapshot) async {
        guard let manifest = snapshot.manifest else { return }
        guard snapshot.role != .host else { return }
        guard didStartGameSessionID != manifest.sessionID else { return }

        do {
            let builder = MultiplayerGameSetupBuilder()
            let setup = try await builder.makeSetup(from: manifest, localClientID: snapshot.localClientID)
            let dispatcher = await self.dispatcher
            await dispatcher.actions { GameEffect.startGame(setup) }
            didStartGameSessionID = manifest.sessionID
            await flushBufferedCommands()
        } catch {
            await reportError("Failed to start multiplayer game: \(error.localizedDescription)")
        }
    }

    private func maybeSendDefaultLobbyUpdate(from snapshot: MultiplayerSnapshot) async {
        guard snapshot.manifest == nil else { return }
        guard !didSendInitialLobbyUpdate else { return }
        guard case .connected = snapshot.connection else { return }

        let name: String
        if let stored = await lobbyIdentityStore.loadDisplayName(), !stored.isEmpty {
            name = stored
        } else {
            #if canImport(UIKit)
            name = await MainActor.run { UIDevice.current.name }
            #else
            name = "Player"
            #endif
        }

        let preferredColor = await lobbyIdentityStore.loadPreferredColor()

        do {
            try await engine.updateLobby(displayName: name, preferredColor: preferredColor, isReady: false)
            didSendInitialLobbyUpdate = true
        } catch {
            // Retry on next snapshot.
        }
    }

    private func handleCommittedCommand(sessionID: UUID, committed: CommittedCommand) async {
        // If the local engine hasn’t started yet, buffer committed commands to apply after startGame.
        guard let startedSessionID = didStartGameSessionID else {
            bufferedCommittedCommands.append((sessionID: sessionID, command: committed))
            return
        }

        guard sessionID == startedSessionID else {
            bufferedCommittedCommands.append((sessionID: sessionID, command: committed))
            return
        }

        // Ignore stale buffered commands from previous sessions.
        let current = await engine.currentSnapshot()
        guard current.manifest?.sessionID == startedSessionID else {
            bufferedCommittedCommands.append((sessionID: sessionID, command: committed))
            return
        }

        await apply(commandID: committed.commandID, command: committed.command)
    }

    private func handleMatchEnded(_ payload: MatchEndedPayload) async {
        didStartGameSessionID = nil
        bufferedCommittedCommands.removeAll()

        let dispatcher = await self.dispatcher
        await dispatcher.actions { UI.GameBoard.Action.resetToSetup }
        await dispatcher.actions { MultiplayerAction.setLastError(payload.message) }
    }

    private func flushBufferedCommands() async {
        guard let expectedSessionID = didStartGameSessionID else { return }
        guard !bufferedCommittedCommands.isEmpty else { return }

        let buffered = bufferedCommittedCommands
            .filter { $0.sessionID == expectedSessionID }
            .sorted(by: { $0.command.seq < $1.command.seq })
        bufferedCommittedCommands.removeAll(where: { $0.sessionID == expectedSessionID })
        for entry in buffered {
            await apply(commandID: entry.command.commandID, command: entry.command.command)
        }
    }

    private func apply(commandID: UUID, command: GameCommand) async {
        let effect: GameEffect
        switch command {
        case let .placeTile(coordinate, rotation):
            effect = .placeTile(.init(coordinate: coordinate, rotation: rotation))
        case let .placeMeeple(featureID, pose, coordinate, connectionID):
            effect = .placeMeeple(.init(featureID: featureID, pose: pose, coordinate: coordinate, connectionID: connectionID))
        case let .placeHut(featureID, coordinate, connectionID):
            effect = .placeHut(.init(featureID: featureID, coordinate: coordinate, connectionID: connectionID))
        case .passMeepleAction:
            effect = .passMeepleAction
        case let .returnMeeple(featureID, occupantIndex, player, piece):
            effect = .returnMeeple(.init(featureID: featureID, occupantIndex: occupantIndex, player: player, piece: piece))
        }

        let dispatcher = await self.dispatcher
        await dispatcher.actions {
            // Only clear the optimistic placement for this move when we observe the authoritative commit
            // (or an explicit rejection). This keeps the UI unambiguous after reconnect.
            UI.GameBoard.Action.clearOptimisticPlacement(commandID: commandID)
            effect
        }
    }

    private func reportError(_ message: String) async {
        let dispatcher = await self.dispatcher
        await dispatcher.actions { MultiplayerAction.setLastError(message) }
    }
}
