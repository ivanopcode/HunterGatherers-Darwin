import Foundation
import Testing
import Relux
import MultiplayerAPI
import MultiplayerCore
import HunterGatherersCore
@testable import TundraClans

@Suite("Multiplayer network stability debounce", .serialized)
struct MultiplayerNetworkStabilityDebounceTests {
    @Test
    func emitsStableOnlyAfterDebounceWindow() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let relux = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            let gameBoardState = await MainActor.run { UI.GameBoard.GameBoardState() }
            let multiplayerState = await MainActor.run { MultiplayerState(localClientID: "localClient") }

            let suiteName = "MultiplayerNetworkStabilityDebounceTests.\(UUID().uuidString)"
            let lobbyStore = LobbyIdentityStore(suiteName: suiteName)
            let matchStore = MultiplayerMatchStore(suiteName: suiteName)

            let transport = CapturingTransport(peerID: "localPeer")
            let engine = MultiplayerEngine(transport: transport, localClientID: "localClient")
            let monitor = TestNetworkMonitor()
            let saga = MultiplayerSaga(
                engine: engine,
                lobbyIdentityStore: lobbyStore,
                matchStore: matchStore,
                networkMonitor: monitor,
                stabilizationDebounceSeconds: 0.2
            )

            let gameBoardModule = await MainActor.run { TestGameBoardModule(state: gameBoardState) }
            let multiplayerModule = await MainActor.run { MultiplayerModule(state: multiplayerState, saga: saga) }

            _ = await relux.register { gameBoardModule }
            _ = await relux.register { multiplayerModule }
            await saga.injectDispatcher(relux.dispatcher)

            await relux.dispatcher.actions { MultiplayerEffect.startSharePlayListening }

            try await waitUntil(timeout: 1.0) {
                let snapshot = await engine.currentSnapshot()
                return snapshot.connection.isConnected
            }

            let sessionID = UUID()
            let tileDB = TileDatabaseIdentity(resourceName: "tile_db_new.json", sha256: "TEST_SHA")
            let decks = TileDeckSetDTO(startTileID: "START_01", regularDeck: ["T1"], menhirDeck: [])
            let manifest = SessionManifest(
                sessionID: sessionID,
                hostClientID: "localClient",
                rulesVersion: "TEST_RULES",
                tileDatabase: tileDB,
                startCoordinate: .init(x: 0, y: 0),
                decks: decks,
                players: [
                    PlayerAssignment(clientID: "localClient", playerColor: .yellow, displayName: "Host")
                ]
            )

            try await engine.becomeHost(manifest: manifest)

            try await waitUntil(timeout: 1.0) {
                await MainActor.run { multiplayerState.snapshot.manifest?.sessionID == sessionID }
            }

            // Match-start sync may emit an initial stable status. Ignore it for this test.
            try await waitUntil(timeout: 1.0) {
                let statuses = await transport.sentClientStatusPayloads()
                return statuses.contains(where: { $0.isStable })
            }

            await transport.clearSentEnvelopes()

            // Baseline: stable connection.
            await monitor.yield(.init(isConnected: true, isExpensive: false))

            // Simulate a network change (e.g. Wi‑Fi ↔ cellular) while still connected.
            await monitor.yield(.init(isConnected: true, isExpensive: true))

            try await waitUntil(timeout: 1.0) {
                let statuses = await transport.sentClientStatusPayloads()
                return statuses.contains(where: { !$0.isStable })
            }

            // Must not emit a stable status immediately.
            try await Task.sleep(nanoseconds: 50_000_000)
            let earlyStatuses = await transport.sentClientStatusPayloads()
            #expect(!earlyStatuses.contains(where: { $0.isStable }))

            // Stable status should be emitted once the debounce window elapses.
            try await waitUntil(timeout: 1.0) {
                let statuses = await transport.sentClientStatusPayloads()
                return statuses.contains(where: { $0.isStable })
            }
        }
    }
}

@MainActor
private struct TestGameBoardModule: Relux.Module {
    let states: [any Relux.AnyState]
    let sagas: [any Relux.Saga] = []

    init(state: UI.GameBoard.GameBoardState) {
        self.states = [state]
    }
}

private actor TestNetworkMonitor: NetworkConnectionMonitoring {
    private let stream: AsyncStream<NetworkConnectionStatus>
    private let continuation: AsyncStream<NetworkConnectionStatus>.Continuation

    init() {
        let (stream, continuation) = AsyncStream<NetworkConnectionStatus>.makeStream()
        self.stream = stream
        self.continuation = continuation
    }

    func statusUpdates() async -> AsyncStream<NetworkConnectionStatus> {
        stream
    }

    func yield(_ status: NetworkConnectionStatus) {
        continuation.yield(status)
    }
}

private actor CapturingTransport: MultiplayerTransport {
    let id: String = "capturing"
    let capabilities: TransportCapabilities = .init(isOrderedReliable: true, supportsTargetedSend: true, maxPayloadBytes: nil)

    private let peerID: PeerID
    private var isConnected: Bool = false

    private let eventsStream: AsyncStream<MultiplayerTransportEvent>
    private let eventsContinuation: AsyncStream<MultiplayerTransportEvent>.Continuation

    private let incomingStream: AsyncStream<MultiplayerEnvelope>
    private let incomingContinuation: AsyncStream<MultiplayerEnvelope>.Continuation

    private var sentEnvelopes: [MultiplayerEnvelope] = []

    nonisolated var events: AsyncStream<MultiplayerTransportEvent> { eventsStream }
    nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { incomingStream }

    init(peerID: PeerID) {
        self.peerID = peerID
        let (events, eventsContinuation) = AsyncStream<MultiplayerTransportEvent>.makeStream()
        self.eventsStream = events
        self.eventsContinuation = eventsContinuation

        let (incoming, incomingContinuation) = AsyncStream<MultiplayerEnvelope>.makeStream()
        self.incomingStream = incoming
        self.incomingContinuation = incomingContinuation
    }

    func connect() async throws {
        eventsContinuation.yield(.connecting)
        isConnected = true
        eventsContinuation.yield(.connected(localPeer: peerID, peers: []))
    }

    func disconnect() async {
        guard isConnected else { return }
        isConnected = false
        eventsContinuation.yield(.disconnected(reason: nil))
        incomingContinuation.finish()
    }

    func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws {
        guard isConnected else { throw MultiplayerTransportError.notConnected }
        sentEnvelopes.append(envelope)
    }

    func broadcast(_ envelope: MultiplayerEnvelope) async throws {
        guard isConnected else { throw MultiplayerTransportError.notConnected }
        sentEnvelopes.append(envelope)
    }

    func clearSentEnvelopes() {
        sentEnvelopes.removeAll()
    }

    func sentClientStatusPayloads() -> [ClientStatusPayload] {
        sentEnvelopes.compactMap { envelope in
            if case let .clientStatus(status) = envelope.payload {
                return status
            }
            return nil
        }
    }
}

private func waitUntil(timeout: TimeInterval, condition: @escaping @Sendable () async -> Bool) async throws {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if await condition() { return }
        try await Task.sleep(nanoseconds: 20_000_000)
    }
    throw TimeoutError()
}

private struct TimeoutError: Error {}

private extension MultiplayerConnectionState {
    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}
