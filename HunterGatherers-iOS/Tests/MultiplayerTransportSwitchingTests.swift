import Foundation
import Testing
import Relux
import MultiplayerAPI
import MultiplayerCore
@testable import TundraClans

@Suite("Multiplayer transport switching", .serialized)
struct MultiplayerTransportSwitchingTests {
    @Test func leavingOnlineRestoresAFreshSharePlayListener() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let relux = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            let suiteName = "MultiplayerTransportSwitchingTests.\(UUID().uuidString)"
            let lobbyStore = LobbyIdentityStore(suiteName: suiteName)
            let matchStore = MultiplayerMatchStore(suiteName: suiteName)
            let tracker = SwitchingTransportTracker()
            let localClientID = ClientID("local-client")

            let initialSharePlay = SwitchingTransport(name: "shareplay-initial", tracker: tracker)
            let initialEngine = MultiplayerEngine(transport: initialSharePlay, localClientID: localClientID)
            let multiplayerState = await MainActor.run { MultiplayerState(localClientID: localClientID) }
            let saga = MultiplayerSaga(
                engine: initialEngine,
                lobbyIdentityStore: lobbyStore,
                matchStore: matchStore,
                makeSharePlayEngine: {
                    MultiplayerEngine(
                        transport: SwitchingTransport(name: "shareplay-restored", tracker: tracker),
                        localClientID: localClientID
                    )
                },
                makeRelayEngine: { roomCode in
                    MultiplayerEngine(
                        transport: SwitchingTransport(name: "relay-\(roomCode)", tracker: tracker),
                        localClientID: localClientID
                    )
                }
            )

            let module = await MainActor.run { MultiplayerModule(state: multiplayerState, saga: saga) }
            _ = await relux.register { module }
            await saga.injectDispatcher(relux.dispatcher)

            await relux.dispatcher.actions { MultiplayerEffect.startSharePlayListening }
            try await waitUntil {
                await tracker.didConnect("shareplay-initial")
            }

            await relux.dispatcher.actions { MultiplayerEffect.startRelaySession(room: " ab-cd ") }
            try await waitUntil {
                let selection = await MainActor.run { multiplayerState.activeTransport }
                guard selection == .online(roomCode: "ABCD") else { return false }
                return await tracker.didConnect("relay-ABCD")
            }

            await relux.dispatcher.actions { MultiplayerEffect.leaveSession }
            try await waitUntil {
                let selection = await MainActor.run { multiplayerState.activeTransport }
                guard selection == .sharePlay else { return false }
                return await tracker.didConnect("shareplay-restored")
            }

            #expect(await tracker.didDisconnect("shareplay-initial"))
            #expect(await tracker.didDisconnect("relay-ABCD"))
        }
    }
}

private actor SwitchingTransportTracker {
    private var connected: Set<String> = []
    private var disconnected: Set<String> = []

    func recordConnected(_ name: String) {
        connected.insert(name)
    }

    func recordDisconnected(_ name: String) {
        disconnected.insert(name)
    }

    func didConnect(_ name: String) -> Bool {
        connected.contains(name)
    }

    func didDisconnect(_ name: String) -> Bool {
        disconnected.contains(name)
    }
}

private actor SwitchingTransport: MultiplayerTransport {
    nonisolated let id: String
    nonisolated let capabilities = TransportCapabilities(
        isOrderedReliable: true,
        supportsTargetedSend: true,
        maxPayloadBytes: nil
    )

    private let name: String
    private let tracker: SwitchingTransportTracker
    private let eventsStream: AsyncStream<MultiplayerTransportEvent>
    private let eventContinuation: AsyncStream<MultiplayerTransportEvent>.Continuation
    private let incomingStream: AsyncStream<MultiplayerEnvelope>

    nonisolated var events: AsyncStream<MultiplayerTransportEvent> { eventsStream }
    nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { incomingStream }

    init(name: String, tracker: SwitchingTransportTracker) {
        self.id = name
        self.name = name
        self.tracker = tracker
        (eventsStream, eventContinuation) = AsyncStream<MultiplayerTransportEvent>.makeStream()
        (incomingStream, _) = AsyncStream<MultiplayerEnvelope>.makeStream()
    }

    func connect() async throws {
        await tracker.recordConnected(name)
        eventContinuation.yield(.connecting)
        eventContinuation.yield(.connected(localPeer: PeerID("peer-\(name)"), peers: []))
    }

    func disconnect() async {
        await tracker.recordDisconnected(name)
        eventContinuation.yield(.disconnected(reason: nil))
    }

    func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws {}
    func broadcast(_ envelope: MultiplayerEnvelope) async throws {}
}

private func waitUntil(
    timeout: TimeInterval = 2,
    condition: @escaping @Sendable () async -> Bool
) async throws {
    let deadline = Date().addingTimeInterval(timeout)
    while Date() < deadline {
        if await condition() { return }
        try await Task.sleep(for: .milliseconds(20))
    }
    struct Timeout: Error {}
    throw Timeout()
}
