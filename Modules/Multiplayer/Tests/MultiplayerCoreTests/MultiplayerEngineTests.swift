import Foundation
import Testing
import MultiplayerAPI
import HunterGatherersCore
@testable import MultiplayerCore

/// In-memory match persistence for tests, tracking whether a session record was cleared.
private actor InMemoryMatchStore: MultiplayerMatchPersisting {
    private var states: [UUID: MultiplayerMatchPersistedState] = [:]
    private(set) var clearedSessionIDs: Set<UUID> = []

    func load(sessionID: UUID) async -> MultiplayerMatchPersistedState? {
        states[sessionID]
    }

    func save(_ state: MultiplayerMatchPersistedState) async {
        states[state.manifest.sessionID] = state
    }

    func clear(sessionID: UUID) async {
        states.removeValue(forKey: sessionID)
        clearedSessionIDs.insert(sessionID)
    }
}

/// Records the sequence numbers of `.readyToApply` events the engine emits.
private actor ReadyToApplyProbe {
    private(set) var appliedSeqs: [Int] = []

    func record(_ event: MultiplayerEngineEvent) {
        if case let .readyToApply(_, command) = event {
            appliedSeqs.append(command.seq)
        }
    }

    func count() -> Int { appliedSeqs.count }
}

/// Captures the `proposerSeat` the engine resolves and forwards to the validator.
private actor SeatCapturingValidator: CommandValidating {
    private(set) var didCapture = false
    private(set) var capturedSeat: PlayerColor?

    func validate(_ command: GameCommand, from proposer: PeerID, proposerSeat: PlayerColor?) async throws {
        didCapture = true
        capturedSeat = proposerSeat
    }
}

@Suite("Multiplayer engine", .serialized)
struct MultiplayerEngineTests {
    @Test(arguments: EngineTestTransportKind.allCases)
    func hostSendsSyncOnPeerJoin(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "host")
        let clientTransport = network.makeTransport(peerID: "client")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func hostSendsSyncOnHelloWhenPeerJoinEventIsMissed(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        await network.suppressPeerJoinedNotifications(to: "aPeer")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientProposesHostCommitsInOrder(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "host")
        let clientTransport = network.makeTransport(peerID: "client")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced
        }

        try await client.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 1 && clientSnapshot.lastAppliedSeq == 1
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientProposesRotateAndUndoCommands(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "host")
        let clientTransport = network.makeTransport(peerID: "client")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced
        }

        try await client.submit(.rotateCommittedTile(coordinate: .init(x: 0, y: 1), rotation: .degrees90))

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 1 && clientSnapshot.lastAppliedSeq == 1
        }

        try await client.submit(.undoCommittedTilePlacement(coordinate: .init(x: 0, y: 1)))

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 2 && clientSnapshot.lastAppliedSeq == 2
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func connectThenBecomeHostSyncsAndAppliesCommands(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "a")
        let clientTransport = network.makeTransport(peerID: "b")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let clientSnapshot = await client.currentSnapshot()
            return clientSnapshot.sync == .synced && clientSnapshot.manifest?.sessionID == sessionID
        }

        try await client.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 1 && clientSnapshot.lastAppliedSeq == 1
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func onlyLobbyHostCanBecomeHost(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "bClient", clientClient: "aClient")

        let notHostTransport = network.makeTransport(peerID: "b")
        let hostTransport = network.makeTransport(peerID: "a")

        let notHost = MultiplayerEngine(transport: notHostTransport, localClientID: "bClient")
        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        defer {
            Task { await notHost.stop() }
            Task { await host.stop() }
        }

        try await host.startClient()
        try await notHost.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await notHost.currentSnapshot()
            return snapshot.connection.isConnected
        }

        do {
            try await notHost.becomeHost(manifest: manifest)
            Issue.record("Expected notLobbyHost error")
        } catch let error as MultiplayerEngineError {
            #expect(error == .notLobbyHost)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func lobbyUpdateIsDeliveredWhenHostJoinsLate(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)

        // "b" connects first and sends lobby update before "a" is connected.
        // When "a" joins, it becomes the lobby host (lexicographically smallest peerID),
        // and "b" should re-send its lobby info so the host can broadcast a snapshot.
        let firstTransport = network.makeTransport(peerID: "b")
        let lateHostTransport = network.makeTransport(peerID: "a")

        let first = MultiplayerEngine(transport: firstTransport, localClientID: "bClient")
        let lateHost = MultiplayerEngine(transport: lateHostTransport, localClientID: "aClient")
        defer {
            Task { await first.stop() }
            Task { await lateHost.stop() }
        }

        try await first.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await first.currentSnapshot()
            return snapshot.connection.isConnected
        }

        try await first.updateLobby(displayName: "Bee", preferredColor: .red, isReady: false)

        try await lateHost.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await lateHost.currentSnapshot()
            guard let lobby = hostSnapshot.lobby else { return false }
            let b = lobby.players.first(where: { $0.clientID == "bClient" })
            return lobby.hostClientID == "aClient" && b?.preferredColor == .red && b?.displayName == "Bee"
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func lobbyColorConflictClearsOnClientAndDoesNotReintroduceDuplicates(
        _ kind: EngineTestTransportKind
    ) async throws {
        let network = EngineTestNetwork(kind: kind)

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let firstTransport = network.makeTransport(peerID: "bPeer")
        let secondTransport = network.makeTransport(peerID: "cPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let first = MultiplayerEngine(transport: firstTransport, localClientID: "bClient")
        let second = MultiplayerEngine(transport: secondTransport, localClientID: "cClient")
        defer {
            Task { await host.stop() }
            Task { await first.stop() }
            Task { await second.stop() }
        }

        try await host.startClient()
        try await first.startClient()
        try await second.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let firstSnapshot = await first.currentSnapshot()
            let secondSnapshot = await second.currentSnapshot()
            return hostSnapshot.connection.isConnected
                && firstSnapshot.connection.isConnected
                && secondSnapshot.connection.isConnected
        }

        try await first.updateLobby(displayName: "Bee", preferredColor: .red, isReady: false)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await host.currentSnapshot()
            guard let lobby = snapshot.lobby else { return false }
            let b = lobby.players.first(where: { $0.clientID == "bClient" })
            return lobby.hostClientID == "aClient" && b?.preferredColor == .red
        }

        try await second.updateLobby(displayName: "See", preferredColor: .red, isReady: false)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await host.currentSnapshot()
            guard let lobby = snapshot.lobby else { return false }
            let b = lobby.players.first(where: { $0.clientID == "bClient" })
            let c = lobby.players.first(where: { $0.clientID == "cClient" })
            return b?.preferredColor == .red && c?.preferredColor == nil
        }

        try await waitUntil(timeout: 2.0) {
            let snapshot = await second.currentSnapshot()
            guard let lobby = snapshot.lobby else { return false }

            let connected = lobby.players.filter(\.isConnected)
            let colors = connected.compactMap(\.preferredColor)

            let c = lobby.players.first(where: { $0.clientID == "cClient" })
            return c?.preferredColor == nil && Set(colors).count == colors.count
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func matchPausesOnDisconnectAndResumesOnReconnect(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer1")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.matchState == .inMatchRunning && clientSnapshot.matchState == .inMatchRunning
        }

        await clientTransport.disconnect()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.matchState == .paused(reason: .playerDisconnected(.red))
        }

        do {
            try await host.submit(.passMeepleAction)
            Issue.record("Expected matchPaused error")
        } catch let error as MultiplayerEngineError {
            switch error {
            case .matchPaused:
                break
            default:
                Issue.record("Unexpected error: \(error)")
            }
        } catch {
            Issue.record("Unexpected error: \(error)")
        }

        let clientTransport2 = network.makeTransport(peerID: "bPeer2")
        let client2 = MultiplayerEngine(transport: clientTransport2, localClientID: "bClient")
        defer {
            Task { await client2.stop() }
        }

        try await client2.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client2.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client2.currentSnapshot()
            return hostSnapshot.matchState == .inMatchRunning && clientSnapshot.matchState == .inMatchRunning
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func matchPausesOnClientNetworkUnstableAndResumesOnStable(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        await client.setLocalNetworkStability(isStable: false, reason: "test unstable")

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.matchState == .paused(reason: .playerNetworkUnstable(.red))
                && clientSnapshot.matchState == .paused(reason: .playerNetworkUnstable(.red))
        }

        await client.setLocalNetworkStability(isStable: true, reason: nil)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.matchState == .inMatchRunning && clientSnapshot.matchState == .inMatchRunning
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func hostIgnoresStaleClientStatusSequence(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        await client.setLocalNetworkStability(isStable: false, reason: "test unstable")

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.matchState == .paused(reason: .playerNetworkUnstable(.red))
        }

        // Deliver a stale "stable" status (seq lower than the latest unstable) — host must ignore it.
        let staleStable = ClientStatusPayload(
            clientID: "bClient",
            seq: 0,
            isStable: true,
            reason: "stale",
            activeMatchSessionID: sessionID
        )
        try await clientTransport.broadcast(sessionID: sessionID, payload: .clientStatus(staleStable))

        // Host remains paused.
        try await Task.sleep(nanoseconds: 50_000_000)
        let hostSnapshot = await host.currentSnapshot()
        #expect(hostSnapshot.matchState == .paused(reason: .playerNetworkUnstable(.red)))
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientSyncsOnReconnectWhenHostMissesDisconnect(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        // Simulate SharePlay missing the peer-left event for the host.
        await network.suppressPeerLeftNotifications(to: "aPeer")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        try await host.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 1 && clientSnapshot.lastAppliedSeq == 1
        }

        #expect(await client.currentSnapshot().lastAppliedSeq == 1)
        await client.stop()

        // Host continues committing while the client is disconnected and misses the commit broadcast.
        try await host.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 2
        }

        // Relaunch with the same stable ClientID and a fresh connection-scoped peer. The client should
        // proactively request sync and catch up even though the host missed the old peer-left event.
        let relaunchedTransport = network.makeTransport(peerID: "bPeer2")
        let relaunched = MultiplayerEngine(transport: relaunchedTransport, localClientID: "bClient")
        defer {
            Task { await relaunched.stop() }
        }
        try await relaunched.startClient()

        try await waitUntil(timeout: 2.0) {
            let clientSnapshot = await relaunched.currentSnapshot()
            return clientSnapshot.lastAppliedSeq == 2
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientRetriesSyncRequestWhenFirstRequestIsDropped(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        await network.dropNextCommandCommitted(seq: 1, forPeer: "bPeer")
        await network.dropNextSyncRequest(from: "bPeer", to: "aPeer")

        try await host.submit(.passMeepleAction)
        try await host.submit(.passMeepleAction)
        try await host.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 3 && clientSnapshot.lastAppliedSeq == 3
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func hostCanEndMatchForAllPeers(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        try await host.endMatch()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.manifest == nil && clientSnapshot.manifest == nil
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientRecoversToLobbyAfterMissingMatchEndedWhileDisconnected(
        _ kind: EngineTestTransportKind
    ) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        // Client goes offline and misses `matchEnded`.
        await clientTransport.disconnect()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.matchState == .paused(reason: .playerDisconnected(.red))
        }

        // Host ends the match while client is disconnected.
        try await host.endMatch()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.manifest == nil
        }

        // Relaunch with the same stable ClientID. It should recover to lobby via the host's
        // out-of-band heartbeat even though it missed the match-ended broadcast.
        let relaunchedTransport = network.makeTransport(peerID: "bPeer2")
        let relaunched = MultiplayerEngine(transport: relaunchedTransport, localClientID: "bClient")
        defer {
            Task { await relaunched.stop() }
        }
        try await relaunched.startClient()

        try await waitUntil(timeout: 4.0) {
            let clientSnapshot = await relaunched.currentSnapshot()
            return clientSnapshot.manifest == nil && clientSnapshot.matchState == .lobby
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientDetectsDesyncViaHostHeartbeatHash(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startClient()
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.connection.isConnected && clientSnapshot.connection.isConnected
        }

        try await host.becomeHost(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        try await host.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            let clientSnapshot = await client.currentSnapshot()
            return hostSnapshot.lastAppliedSeq == 1 && clientSnapshot.lastAppliedSeq == 1
        }

        await network.tamperNextPingHash(forPeer: "bPeer")

        try await waitUntil(timeout: 4.0) {
            let clientSnapshot = await client.currentSnapshot()
            return clientSnapshot.matchState == .paused(reason: .resyncing)
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func hostReplaysCommittedCommandsFromStart(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "host")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        defer {
            Task { await host.stop() }
        }

        let probe = EventProbe()
        let eventsTask = Task {
            for await event in await host.events {
                guard !Task.isCancelled else { break }
                await probe.record(event)
            }
        }
        defer { eventsTask.cancel() }

        try await host.startHosting(manifest: manifest)

        try await waitUntil(timeout: 2.0) {
            let snapshot = await host.currentSnapshot()
            return snapshot.connection.isConnected
        }

        try await host.submit(.passMeepleAction)
        try await host.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) {
            await probe.readyToApplyCount() == 2
        }

        await host.replayCommittedCommandsFromStart()

        try await waitUntil(timeout: 2.0) {
            await probe.readyToApplyCount() == 4
        }

        #expect(await probe.didObserveResyncPause())
    }

    private actor EventProbe {
        private var readyToApplyEvents: Int = 0
        private var didObserveResyncPauseFlag: Bool = false

        func record(_ event: MultiplayerEngineEvent) {
            switch event {
            case let .snapshot(snapshot):
                if snapshot.matchState == .paused(reason: .resyncing) {
                    didObserveResyncPauseFlag = true
                }
            case .readyToApply:
                readyToApplyEvents += 1
            case .rejected, .needsFullResync, .matchEnded:
                break
            }
        }

        func readyToApplyCount() -> Int { readyToApplyEvents }

        func didObserveResyncPause() -> Bool { didObserveResyncPauseFlag }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func manifestlessLobbyHostPingDoesNotTearDownActiveMatch(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "hostPeer")
        let clientTransport = network.makeTransport(peerID: "clientPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        // A manifest-less late joiner that elected itself lobby host broadcasts a lobby
        // heartbeat (`activeMatchSessionID: nil`). It must not end the match on anyone.
        let intruderTransport = network.makeTransport(peerID: "aaaPeer")
        try await intruderTransport.connect()
        let lobbyPing = PingPayload(clientID: "intruderClient", activeMatchSessionID: nil, lastAppliedSeq: 0)
        try await intruderTransport.broadcast(sessionID: sessionID, payload: .ping(lobbyPing))

        try await Task.sleep(nanoseconds: 200_000_000)

        let hostSnapshot = await host.currentSnapshot()
        let clientSnapshot = await client.currentSnapshot()
        #expect(hostSnapshot.manifest?.sessionID == sessionID)
        #expect(clientSnapshot.manifest?.sessionID == sessionID)
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func clientStatusStableAfterRestartUnpausesMatch(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "aClient", clientClient: "bClient")

        let hostTransport = network.makeTransport(peerID: "aPeer")
        let clientTransport = network.makeTransport(peerID: "bPeer")

        let host = MultiplayerEngine(transport: hostTransport, localClientID: "aClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "bClient")
        defer {
            Task { await host.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        // Raise the client's status seq before going unstable, then kill the app.
        await client.setLocalNetworkStability(isStable: true, reason: "baseline")
        await client.setLocalNetworkStability(isStable: false, reason: "network transition")

        try await waitUntil(timeout: 2.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.matchState == .paused(reason: .playerNetworkUnstable(.red))
        }

        await client.stop()

        // Relaunch: fresh engine, same ClientID, status seq restarts at 1.
        let relaunchedTransport = network.makeTransport(peerID: "bPeer2")
        let relaunched = MultiplayerEngine(transport: relaunchedTransport, localClientID: "bClient")
        defer {
            Task { await relaunched.stop() }
        }
        try await relaunched.startClient()

        try await waitUntil(timeout: 2.0) {
            let snapshot = await relaunched.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        await relaunched.setLocalNetworkStability(isStable: true, reason: "recovered")

        // The host must accept the restarted client's status stream and unpause.
        try await waitUntil(timeout: 3.0) {
            let hostSnapshot = await host.currentSnapshot()
            return hostSnapshot.matchState == .inMatchRunning
        }
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func forgedMatchEndedFromNonHostPeerIsIgnored(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "hostPeer")
        let clientTransport = network.makeTransport(peerID: "clientPeer")
        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()
        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        // A malicious peer joins, identifies itself (hello), then forges a match-ended
        // broadcast. hello is processed first (FIFO), mapping the peer as a non-host client,
        // so the forged match-ended must be rejected.
        let attacker = network.makeTransport(peerID: "attackerPeer")
        try await attacker.connect()
        try await attacker.broadcast(
            sessionID: sessionID,
            payload: .hello(HelloPayload(clientID: "attacker", displayName: "Attacker"))
        )
        try await attacker.broadcast(
            sessionID: sessionID,
            payload: .matchEnded(MatchEndedPayload(endedByClientID: "attacker", message: "boom"))
        )

        try await Task.sleep(nanoseconds: 200_000_000)

        let hostSnapshot = await host.currentSnapshot()
        let clientSnapshot = await client.currentSnapshot()
        #expect(hostSnapshot.manifest?.sessionID == sessionID)
        #expect(clientSnapshot.manifest?.sessionID == sessionID)
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func forgedCommandCommittedFromNonHostPeerIsRejected(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "hostPeer")
        let clientTransport = network.makeTransport(peerID: "clientPeer")
        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()
        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        let attacker = network.makeTransport(peerID: "attackerPeer")
        try await attacker.connect()
        try await attacker.broadcast(
            sessionID: sessionID,
            payload: .hello(HelloPayload(clientID: "attacker", displayName: "Attacker"))
        )
        try await attacker.broadcast(
            sessionID: sessionID,
            payload: .commandCommitted(CommandCommittedPayload(
                seq: 1,
                commandID: UUID(),
                command: .passMeepleAction
            ))
        )

        try await Task.sleep(nanoseconds: 200_000_000)

        // Neither the host (never ingests peer commits) nor the client (rejected non-host
        // sender) applied the forged command.
        let hostSnapshot = await host.currentSnapshot()
        let clientSnapshot = await client.currentSnapshot()
        #expect(hostSnapshot.lastCommittedSeq == 0)
        #expect(clientSnapshot.lastAppliedSeq == 0)
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func desyncResyncClearsTaintedPersistenceAndReplaysFullLog(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let hostTransport = network.makeTransport(peerID: "hostPeer")
        let clientTransport = network.makeTransport(peerID: "clientPeer")
        let store = InMemoryMatchStore()
        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient")
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient", matchStore: store)
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        let probe = ReadyToApplyProbe()
        let eventsTask = Task {
            for await event in await client.events {
                guard !Task.isCancelled else { break }
                await probe.record(event)
            }
        }
        defer { eventsTask.cancel() }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()
        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced && snapshot.manifest?.sessionID == sessionID
        }

        // Two committed commands establish a persisted prefix on the client.
        try await host.submit(.passMeepleAction)
        try await host.submit(.passMeepleAction)
        try await waitUntil(timeout: 2.0) { await probe.count() == 2 }
        try await waitUntil(timeout: 2.0) {
            (await store.load(sessionID: sessionID))?.lastAppliedSeq == 2
        }

        // Desync-triggered full resync. The tainted persisted prefix must be cleared and the
        // whole authoritative log re-emitted (seqs 1 and 2), not suppressed by re-seeding.
        await client.beginFullResyncFromStart()

        try await waitUntil(timeout: 2.0) { await probe.count() == 4 }
        #expect(await store.clearedSessionIDs.contains(sessionID))
        let seqs = await probe.appliedSeqs
        #expect(seqs == [1, 2, 1, 2])
    }

    @Test(arguments: EngineTestTransportKind.allCases)
    func engineResolvesProposerSeatForValidator(_ kind: EngineTestTransportKind) async throws {
        let network = EngineTestNetwork(kind: kind)
        let sessionID = UUID()
        // makeManifest seats hostClient → .yellow and clientClient → .red.
        let manifest = makeManifest(sessionID: sessionID, hostClient: "hostClient", clientClient: "clientClient")

        let spy = SeatCapturingValidator()
        let hostTransport = network.makeTransport(peerID: "hostPeer")
        let clientTransport = network.makeTransport(peerID: "clientPeer")
        let host = MultiplayerEngine(transport: hostTransport, localClientID: "hostClient", validator: spy)
        let client = MultiplayerEngine(transport: clientTransport, localClientID: "clientClient")
        defer {
            Task { await host.stop() }
            Task { await client.stop() }
        }

        try await host.startHosting(manifest: manifest)
        try await client.startClient()
        try await waitUntil(timeout: 2.0) {
            let snapshot = await client.currentSnapshot()
            return snapshot.sync == .synced
        }

        try await client.submit(.passMeepleAction)

        try await waitUntil(timeout: 2.0) { await spy.didCapture }
        #expect(await spy.capturedSeat == .red)
    }

    private func makeManifest(sessionID: UUID, hostClient: ClientID, clientClient: ClientID) -> SessionManifest {
        let tileDB = TileDatabaseIdentity(resourceName: "tile_db_new.json", sha256: "TEST_SHA")
        let decks = TileDeckSetDTO(startTileID: "START_01", regularDeck: ["T1"], menhirDeck: [])
        return SessionManifest(
            sessionID: sessionID,
            hostClientID: hostClient,
            rulesVersion: "TEST_RULES",
            tileDatabase: tileDB,
            startCoordinate: .init(x: 0, y: 0),
            decks: decks,
            players: [
                PlayerAssignment(clientID: hostClient, playerColor: .yellow),
                PlayerAssignment(clientID: clientClient, playerColor: .red)
            ]
        )
    }

    private func waitUntil(timeout: TimeInterval, condition: @escaping @Sendable () async -> Bool) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if await condition() { return }
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        throw TimeoutError()
    }
}

private struct TimeoutError: Error {}

private extension MultiplayerConnectionState {
    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}
