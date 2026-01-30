import Foundation
import Testing
import Relux
import MultiplayerAPI
import MultiplayerCore
import HunterGatherersCore
@testable import TundraClans

@Suite("Multiplayer optimistic placement", .serialized)
struct MultiplayerOptimisticPlacementTests {
    @Test
    func clearsOptimisticPlacementOnSubmitFailure() async throws {
        try await ReluxTestIsolation.shared.withExclusiveRelux {
            let relux = await Relux(
                logger: Relux.Testing.Logger(),
                appStore: Relux.Store(),
                rootSaga: Relux.RootSaga()
            )

            let gameBoardState = await MainActor.run { UI.GameBoard.GameBoardState() }
            let multiplayerState = await MainActor.run { MultiplayerState(localClientID: "localClient") }

            let suiteName = "MultiplayerOptimisticPlacementTests.\(UUID().uuidString)"
            let lobbyStore = LobbyIdentityStore(suiteName: suiteName)
            let matchStore = MultiplayerMatchStore(suiteName: suiteName)

            let engine = MultiplayerEngine(transport: NoopTransport(), localClientID: "localClient")
            let saga = MultiplayerSaga(engine: engine, lobbyIdentityStore: lobbyStore, matchStore: matchStore)

            let gameBoardModule = await MainActor.run { TestGameBoardModule(state: gameBoardState) }
            let multiplayerModule = await MainActor.run { MultiplayerModule(state: multiplayerState, saga: saga) }

            _ = await relux.register { gameBoardModule }
            _ = await relux.register { multiplayerModule }
            await saga.injectDispatcher(relux.dispatcher)

            let commandID = UUID()
            let coordinate = Coordinate(x: 0, y: 0)
            let rotation: Rotation = .degrees0
            let tile = TileDefinition(id: "T", deck: .regular, edges: [:], connections: [])

            await relux.dispatcher.actions {
                UI.GameBoard.Action.setOptimisticPlacement(.init(
                    commandID: commandID,
                    tile: tile,
                    coordinate: coordinate,
                    rotation: rotation
                ))
            }

            await relux.dispatcher.actions {
                MultiplayerEffect.submit(commandID: commandID, command: .placeTile(coordinate: coordinate, rotation: rotation))
            }

            try await waitUntil(timeout: 1.0) {
                await MainActor.run { gameBoardState.optimisticPlacement == nil }
            }

            let lastError = await MainActor.run { multiplayerState.lastError }
            #expect(lastError != nil)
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

private actor NoopTransport: MultiplayerTransport {
    let id: String = "noop"
    let capabilities: TransportCapabilities = .init(isOrderedReliable: true, supportsTargetedSend: true, maxPayloadBytes: nil)

    private let eventsStream: AsyncStream<MultiplayerTransportEvent>
    private let eventsContinuation: AsyncStream<MultiplayerTransportEvent>.Continuation

    private let incomingStream: AsyncStream<MultiplayerEnvelope>
    private let incomingContinuation: AsyncStream<MultiplayerEnvelope>.Continuation

    nonisolated var events: AsyncStream<MultiplayerTransportEvent> { eventsStream }
    nonisolated var incomingEnvelopes: AsyncStream<MultiplayerEnvelope> { incomingStream }

    init() {
        let (events, eventsContinuation) = AsyncStream<MultiplayerTransportEvent>.makeStream()
        self.eventsStream = events
        self.eventsContinuation = eventsContinuation

        let (incoming, incomingContinuation) = AsyncStream<MultiplayerEnvelope>.makeStream()
        self.incomingStream = incoming
        self.incomingContinuation = incomingContinuation
    }

    func connect() async throws {
        eventsContinuation.yield(.connecting)
    }

    func disconnect() async {
        eventsContinuation.yield(.disconnected(reason: nil))
        incomingContinuation.finish()
    }

    func send(_ envelope: MultiplayerEnvelope, to peers: Set<PeerID>) async throws {
        throw MultiplayerTransportError.notConnected
    }

    func broadcast(_ envelope: MultiplayerEnvelope) async throws {
        throw MultiplayerTransportError.notConnected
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
